import AppKit
import SwiftTerm

/// ドラッグ&ドロップ対応のターミナルビュー
/// 画像ファイルやスクリーンショットをドラッグ&ドロップすると、
/// そのファイルパスをターミナルに入力する
class DroppableTerminalView: LocalProcessTerminalView {

    // MARK: - Properties

    /// ドラッグ中かどうか
    private var isReceivingDrag = false

    /// ドロップ時のコールバック（オプション）
    var onImageDropped: ((URL) -> Void)?

    /// ターミナル出力変更時のコールバック（最終行のテキストを通知）
    var onTerminalOutputChanged: ((String) -> Void)?

    /// 出力変更の検出用デバウンスタイマー
    private var outputDebounceTimer: Timer?

    /// デバウンス間隔（秒）
    private static let outputDebounceInterval: TimeInterval = 0.5

    /// ドラッグ中の視覚的フィードバック用オーバーレイ
    private lazy var dropOverlayView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.systemBlue.withAlphaComponent(0.2).cgColor
        view.layer?.borderColor = NSColor.systemBlue.cgColor
        view.layer?.borderWidth = 2.0
        view.layer?.cornerRadius = 4.0
        view.isHidden = true
        return view
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupDropTarget()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupDropTarget()
    }

    // MARK: - Setup

    /// ドラッグ&ドロップのターゲットとして登録
    private func setupDropTarget() {
        // ファイルURL、TIFF（スクリーンショット）、PNGを受け付ける
        registerForDraggedTypes([.fileURL, .tiff, .png])

        // オーバーレイビューを追加
        addSubview(dropOverlayView)
        dropOverlayView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dropOverlayView.topAnchor.constraint(equalTo: topAnchor),
            dropOverlayView.leadingAnchor.constraint(equalTo: leadingAnchor),
            dropOverlayView.trailingAnchor.constraint(equalTo: trailingAnchor),
            dropOverlayView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    // MARK: - Visual Feedback

    /// ドラッグ中の視覚的フィードバックを表示
    private func showDropFeedback() {
        dropOverlayView.isHidden = false
    }

    /// ドラッグ中の視覚的フィードバックを非表示
    private func hideDropFeedback() {
        dropOverlayView.isHidden = true
    }

    // MARK: - NSDraggingDestination

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let pasteboard = sender.draggingPasteboard

        // ファイルURLの場合
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL],
           !urls.isEmpty {
            // 画像ファイルのみ受け付ける
            for url in urls {
                if isImageFile(url: url) {
                    isReceivingDrag = true
                    showDropFeedback()
                    return .copy
                }
            }
        }

        // ペーストボードに画像データがある場合（スクリーンショットなど）
        if pasteboard.canReadItem(withDataConformingToTypes: [NSPasteboard.PasteboardType.tiff.rawValue,
                                                               NSPasteboard.PasteboardType.png.rawValue]) {
            isReceivingDrag = true
            showDropFeedback()
            return .copy
        }

        return []
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        return isReceivingDrag ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        isReceivingDrag = false
        hideDropFeedback()
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return isReceivingDrag
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        defer {
            isReceivingDrag = false
            hideDropFeedback()
        }

        let pasteboard = sender.draggingPasteboard

        // ファイルURLの場合
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            for url in urls {
                if isImageFile(url: url) {
                    insertImagePath(url)
                    return true
                }
            }
        }

        // ペーストボードから画像データを取得（スクリーンショットなど）
        if let imageData = pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .png) {
            if let savedURL = saveImageToTempFile(imageData: imageData) {
                insertImagePath(savedURL)
                return true
            }
        }

        return false
    }

    override func concludeDragOperation(_ sender: NSDraggingInfo?) {
        hideDropFeedback()
    }

    // MARK: - Terminal Output Monitoring

    /// ターミナル出力の変更を通知（デバウンス付き）
    /// SwiftTermWrapperViewのCoordinatorから呼び出される
    func notifyOutputChanged() {
        // デバウンス: 短時間に大量の出力がある場合にコールバックを間引く
        outputDebounceTimer?.invalidate()
        outputDebounceTimer = Timer.scheduledTimer(withTimeInterval: Self.outputDebounceInterval, repeats: false) { [weak self] _ in
            self?.checkTerminalOutput()
        }
    }

    /// ターミナルバッファから最終行を取得してコールバックを呼び出す
    private func checkTerminalOutput() {
        let terminal = getTerminal()
        let cursorRow = terminal.buffer.y

        // Terminal.getLine(row:)はpublic APIでビューポート内の行を取得
        guard let line = terminal.getLine(row: cursorRow) else { return }
        let lineText = line.translateToString(trimRight: true)
        let trimmedLine = lineText.trimmingCharacters(in: CharacterSet.whitespaces)

        if !trimmedLine.isEmpty {
            onTerminalOutputChanged?(trimmedLine)
        }
    }

    // MARK: - Helper Methods

    /// URLが画像ファイルかどうかを判定
    /// - Parameter url: チェックするURL
    /// - Returns: 画像ファイルの場合はtrue
    private func isImageFile(url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return Constants.DragAndDrop.supportedImageExtensions.contains(ext)
    }

    /// 画像データを一時ファイルに保存
    /// - Parameter imageData: 保存する画像データ
    /// - Returns: 保存されたファイルのURL（失敗時はnil）
    private func saveImageToTempFile(imageData: Data) -> URL? {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(Constants.DragAndDrop.tempDirectoryName)

        // ディレクトリを作成
        do {
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        } catch {
            print("[DroppableTerminalView] 一時ディレクトリの作成に失敗: \(error.localizedDescription)")
            return nil
        }

        // タイムスタンプでファイル名を生成
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = formatter.string(from: Date())
        let filename = "\(Constants.DragAndDrop.screenshotPrefix)\(timestamp).png"
        let fileURL = tempDir.appendingPathComponent(filename)

        // ファイルに保存
        do {
            try imageData.write(to: fileURL)
            print("[DroppableTerminalView] スクリーンショットを保存: \(fileURL.path)")
            return fileURL
        } catch {
            print("[DroppableTerminalView] スクリーンショットの保存に失敗: \(error.localizedDescription)")
            return nil
        }
    }

    /// 画像パスをターミナルに入力
    /// - Parameter url: 画像ファイルのURL
    private func insertImagePath(_ url: URL) {
        // パスをエスケープ（スペースなど特殊文字対応）
        let escapedPath = url.path.replacingOccurrences(of: " ", with: "\\ ")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "(", with: "\\(")
            .replacingOccurrences(of: ")", with: "\\)")

        // ターミナルにパスを送信
        send(txt: escapedPath)

        // コールバックを呼び出し
        onImageDropped?(url)

        print("[DroppableTerminalView] 画像パスを入力: \(escapedPath)")
    }
}
