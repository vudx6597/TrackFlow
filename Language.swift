import Foundation

// The Vietnamese keys for motions are also the on-disk rule IDs.
// Translate only at the UI boundary so switching languages never rewrites rules.
enum Language {
  static let codes = ["vi", "en", "zh-Hans", "ja"]
  static let names = ["Tiếng Việt", "English", "简体中文", "日本語"]
  static var current = preferred()
  static func preferred() -> Int {
    if let saved = UserDefaults.standard.string(forKey: "interfaceLanguage"),
      let index = codes.firstIndex(of: saved)
    {
      return index
    }
    let code = Locale.preferredLanguages.first ?? "en"
    if code.hasPrefix("zh") { return 2 }
    return codes.firstIndex { code.hasPrefix($0) } ?? 1
  }
  static let strings: [String: [String]] = {
    var result = [String: [String]]()
    for line in table.split(separator: "\n") {
      let columns = line.components(separatedBy: "|")
      precondition(columns.count == 4 && result[columns[0]] == nil)
      result[columns[0]] = columns
    }
    return result
  }()
  static let table = """
    Cài đặt|Settings|设置|設定
    Xong|Done|完成|完了
    Cử chỉ|Gesture|手势|ジェスチャ
    Thao tác|Action|操作|アクション
    Thêm cử chỉ|Add gesture|添加手势|ジェスチャを追加
    Thêm|Add|添加|追加
    Xoá quy tắc|Remove rule|删除规则|ルールを削除
    Chọn cử chỉ để thêm hoặc thay thế.|Choose a gesture to add or replace.|选择要添加或替换的手势。|追加または変更するジェスチャを選びます。
    Chưa có cử chỉ|No gestures yet|暂无手势|ジェスチャがありません
    Tắt cho trình duyệt|Disable in browsers|在浏览器中停用|ブラウザで無効化
    Quy tắc riêng được ưu tiên trong Safari và Chrome.|Browser rules take priority in Safari and Chrome.|Safari 和 Chrome 优先使用浏览器规则。|Safari と Chrome では個別のルールが優先されます。
    Cài đặt TrackFlow…|TrackFlow Settings…|TrackFlow 设置…|TrackFlow 設定…
    Thực thi cử chỉ|Enable gestures|启用手势|ジェスチャを有効にする
    Kết nối lại|Reconnect|重新连接|再接続
    Thoát TrackFlow|Quit TrackFlow|退出 TrackFlow|TrackFlow を終了
    Cử chỉ trackpad|Trackpad gestures|触控板手势|トラックパッドのジェスチャ
    Mọi ứng dụng|All apps|所有应用|すべてのアプリ
    Đặt lại…|Reset…|重置…|リセット…
    Thử cử chỉ|Live preview|手势预览|プレビュー
    Thử vuốt ba ngón|Try a three-finger swipe|试试三指轻扫|3本指でスワイプ
    Thả tay để xem kết quả|Lift your fingers to see the result|抬起手指查看结果|指を離すと結果が表示されます
    Kết nối|Connected|已连接|接続中
    Chưa kết nối|Disconnected|未连接|未接続
    Ngôn ngữ|Language|语言|言語
    Mở khi đăng nhập|Open at login|登录时打开|ログイン時に開く
    Cấp quyền Trợ năng|Grant Accessibility access|授予辅助功能权限|アクセシビリティを許可
    Chưa có trackpad. Nhấn ↻ để kết nối lại.|No trackpad detected. Use ↻ to reconnect.|未检测到触控板。点按 ↻ 重新连接。|トラックパッドが見つかりません。↻ で再接続してください。
    Thoát Multitouch để tránh chạy lệnh hai lần.|Quit Multitouch to avoid duplicate actions.|请退出 Multitouch 以免重复触发。|二重実行を防ぐため Multitouch を終了してください。
    Thiếu quyền gửi phím.|Keystroke access required.|需要发送按键的权限。|キー入力の送信許可が必要です。
    Thiếu quyền Trợ năng.|Accessibility access required.|需要辅助功能权限。|アクセシビリティの許可が必要です。
    Thử tại đây. Chuyển sang ứng dụng khác để thực thi.|Preview here. Switch to another app to perform actions.|在此预览，切换到其他应用后执行操作。|ここではプレビューのみです。他のアプリに切り替えると実行されます。
    Chế độ thử · Không gửi lệnh.|Preview only. Actions are off.|仅预览，不执行操作。|プレビューのみ。操作は無効です。
    Quãng vuốt|Swipe distance|轻扫距离|スワイプ距離
    Ngắn|Short|短|短い
    Dài|Long|长|長い
    Cài đặt Trackpad|Trackpad settings|触控板设置|トラックパッド設定
    Tự động lưu|Saved automatically|自动保存|自動保存
    Chạm nhanh ở góc trên bên phải.|Tap the top-right corner of your trackpad.|轻点触控板右上角。|トラックパッドの右上をタップします。
    Đặt 4 ngón, nhấc 3 ngón rồi vuốt ngón còn lại xuống.|Place four fingers, lift three, then swipe down with the remaining finger.|放上四指，抬起三指，用剩下的一指向下轻扫。|4本指を置き、3本を離して残りの1本で下にスワイプします。
    ↳ Dùng thao tác chung. Nhấn giữ từ 0,55 giây.|↳ Inherits the all-apps action. Hold for at least 0.55 seconds.|↳ 沿用所有应用的操作。按住至少 0.55 秒。|↳ 共通設定を使用。長押しは0.55秒以上です。
    Thả tay để thực hiện. Nhấn giữ từ 0,55 giây.|Lift to trigger. Hold for at least 0.55 seconds.|抬手触发。按住至少 0.55 秒。|指を離すと実行されます。長押しは0.55秒以上です。
    Khôi phục tất cả cử chỉ mặc định?|Restore all default gestures?|恢复所有默认手势？|すべてのジェスチャを初期設定に戻しますか？
    Huỷ|Cancel|取消|キャンセル
    Khôi phục|Restore|恢复|復元
    Ghi phím|Record|录制|記録
    Nhấn tổ hợp…|Press keys…|按下组合键…|キーを入力…
    Vuốt trái|Swipe left|向左轻扫|左にスワイプ
    Vuốt phải|Swipe right|向右轻扫|右にスワイプ
    Vuốt lên|Swipe up|向上轻扫|上にスワイプ
    Vuốt xuống|Swipe down|向下轻扫|下にスワイプ
    Chạm nhanh|Tap|轻点|タップ
    Nhấn giữ|Hold|按住|長押し
    Chụm ngón|Pinch in|捏合|ピンチイン
    Xoè ngón|Spread|张开|ピンチアウト
    Chạm góc trên phải|Top-right tap|轻点右上角|右上をタップ
    4 → 1 vuốt xuống|4 → 1 swipe down|四指转单指下扫|4 → 1 下スワイプ
    Không gán|Unassigned|未分配|未設定
    Tab trước|Previous tab|上一个标签页|前のタブ
    Tab tiếp theo|Next tab|下一个标签页|次のタブ
    Đóng cửa sổ|Close window|关闭窗口|ウインドウを閉じる
    Đóng tab / tài liệu|Close tab or document|关闭标签页或文稿|タブまたは書類を閉じる
    Mở tab|New tab|新建标签页|新規タブ
    Khôi phục tab|Reopen closed tab|重新打开关闭的标签页|閉じたタブを再度開く
    Quay lại|Back|后退|戻る
    Tiến tới|Forward|前进|進む
    Tải lại|Reload|重新加载|再読み込み
    Thu nhỏ cửa sổ|Minimize window|最小化窗口|ウインドウをしまう
    Ẩn ứng dụng|Hide app|隐藏应用|アプリを隠す
    Toàn màn hình|Toggle full screen|切换全屏|フルスクリーン切替
    Mission Control|Mission Control|调度中心|Mission Control
    Cửa sổ ứng dụng|App windows|应用窗口|アプリのウインドウ
    Desktop bên trái|Desktop to the left|左侧桌面|左のデスクトップ
    Desktop bên phải|Desktop to the right|右侧桌面|右のデスクトップ
    Spotlight|Spotlight|聚焦|Spotlight
    Sao chép|Copy|拷贝|コピー
    Dán|Paste|粘贴|ペースト
    Hoàn tác|Undo|撤销|取り消す
    Phóng to|Zoom in|放大|拡大
    Thu nhỏ|Zoom out|缩小|縮小
    Bấm giữa|Middle click|中键点按|中央クリック
    Bấm phải|Right click|右键点按|右クリック
    Phím tắt riêng|Custom shortcut|自定义快捷键|カスタムショートカット
    Thanh địa chỉ · ⌘L|Address bar · ⌘L|地址栏 · ⌘L|アドレスバー · ⌘L
    Thoát app dưới con trỏ|Quit app under pointer|退出指针下的应用|ポインタ下のアプリを終了
    Chỉ thử|Preview|预览|プレビュー
    Chưa gửi · Thiếu quyền Trợ năng|Accessibility permission needed|需要辅助功能权限|アクセシビリティの許可が必要です
    Chưa gửi · Multitouch đang chạy|Multitouch is running|Multitouch 正在运行|Multitouch が起動中です
    Chọn cửa sổ đích trước khi vuốt|Select the target window first|请先选择目标窗口|先に対象のウインドウを選択
    Không thực hiện được|Action failed|操作失败|実行できませんでした
    Đã gửi %@ tới %@|Sent %@ to %@|已发送 %@ 到 %@|%@ を %@ に送信しました
    Ứng dụng|App|应用|アプリ
    Số ngón|Finger count|手指数量|指の本数
    """
}
func L(_ key: String) -> String { Language.strings[key]?[Language.current] ?? key }
func fingerName(_ n: Int) -> String {
  ["\(n) ngón", "\(n) finger" + (n == 1 ? "" : "s"), "\(n) 指", "\(n)本指"][Language.current]
}
