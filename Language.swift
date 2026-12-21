import Foundation

// Vietnamese strings are translation keys only. Rules are stored with the
// ASCII IDs in Rules.swift, so switching languages never rewrites them.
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
    Nhường 3 ngón cho TrackFlow|Give 3 fingers to TrackFlow|将三指手势让给 TrackFlow|3本指を TrackFlow に譲る
    Nhường cử chỉ 3 ngón cho TrackFlow?|Give three-finger gestures to TrackFlow?|将三指手势让给 TrackFlow？|3本指ジェスチャを TrackFlow に譲りますか？
    TrackFlow sẽ đổi cài đặt Trackpad của macOS:|TrackFlow will change these macOS Trackpad settings:|TrackFlow 将更改以下 macOS 触控板设置：|TrackFlow は macOS のトラックパッド設定を次のように変更します：
    Tắt vuốt 3 ngón ngang (chuyển màn hình)|Turn off three-finger horizontal swipe (switch spaces)|关闭三指左右轻扫（切换空间）|3本指の左右スワイプをオフ（操作スペースの切り替え）
    Tắt vuốt 3 ngón dọc (Mission Control, App Exposé)|Turn off three-finger vertical swipe (Mission Control, App Exposé)|关闭三指上下轻扫（调度中心、App Exposé）|3本指の上下スワイプをオフ（Mission Control、App Exposé）
    Tắt chạm 3 ngón (Tra cứu)|Turn off three-finger tap (Look Up)|关闭三指轻点（查询）|3本指タップをオフ（調べる）
    Dùng 4 ngón để vuốt chuyển màn hình|Use four fingers to switch spaces|使用四指切换空间|4本指で操作スペースを切り替える
    Dùng 4 ngón cho Mission Control và App Exposé|Use four fingers for Mission Control and App Exposé|使用四指打开调度中心和 App Exposé|Mission Control と App Exposé を4本指にする
    Dock sẽ khởi động lại. Nếu macOS vẫn phản hồi 3 ngón, hãy đăng xuất rồi đăng nhập lại.|The Dock will restart. If macOS still reacts to three fingers, log out and back in.|程序坞将重新启动。如果 macOS 仍响应三指手势，请注销后重新登录。|Dock が再起動します。macOS がまだ3本指に反応する場合は、ログアウトして再ログインしてください。
    Đổi cài đặt|Change settings|更改设置|設定を変更
    Đã nhường cử chỉ 3 ngón cho TrackFlow|Three-finger gestures now belong to TrackFlow|三指手势已让给 TrackFlow|3本指ジェスチャを TrackFlow に譲りました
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
    Trình duyệt|Browsers|浏览器|ブラウザ
    Tắt cho ứng dụng này|Disable in this app|在此应用中停用|このアプリで無効化
    Ứng dụng khác…|Other app…|其他应用…|その他のアプリ…
    Chọn|Choose|选择|選択
    Trùng với cử chỉ của macOS.|macOS also uses this gesture.|macOS 也使用此手势。|macOS もこのジェスチャを使用しています。
    Trùng với cử chỉ của macOS. Đổi một bên trong Cài đặt Trackpad.|macOS also uses this gesture. Change one of them in Trackpad settings.|macOS 也使用此手势。请在触控板设置中更改其中一个。|macOS もこのジェスチャを使用しています。トラックパッド設定でどちらかを変更してください。
    Quy tắc cho từng ứng dụng được ưu tiên, sau đó đến trình duyệt.|App rules take priority, then browser rules, then all apps.|优先使用应用规则，其次是浏览器规则，最后是所有应用。|アプリのルールが最優先で、次にブラウザ、最後にすべてのアプリが適用されます。
    Xác nhận trước khi thoát ứng dụng|Confirm before quitting apps|退出应用前确认|アプリを終了する前に確認
    Hiện thông báo khi thực hiện|Show a notice for each action|执行时显示提示|実行時に通知を表示
    Không bao giờ thoát|Never quit|永不退出|終了しないアプリ
    %d ứng dụng|%d apps|%d 个应用|%d 個のアプリ
    Chọn để bỏ khỏi danh sách|Choose to remove from the list|选择以从列表中移除|選択するとリストから削除します
    Thêm ứng dụng…|Add app…|添加应用…|アプリを追加…
    Khôi phục danh sách mặc định|Restore default list|恢复默认列表|初期リストに戻す
    Xuất cấu hình…|Export…|导出…|書き出す…
    Nhập cấu hình…|Import…|导入…|読み込む…
    Sao chép chẩn đoán|Copy diagnostics|拷贝诊断信息|診断情報をコピー
    Đã xuất cấu hình|Settings exported|已导出设置|設定を書き出しました
    Đã nhập cấu hình|Settings imported|已导入设置|設定を読み込みました
    Không đọc được tệp cấu hình|This is not a TrackFlow settings file|这不是 TrackFlow 设置文件|TrackFlow の設定ファイルではありません
    Đã sao chép thông tin chẩn đoán|Diagnostics copied. Remove anything private before sharing.|已拷贝诊断信息。分享前请删除隐私内容。|診断情報をコピーしました。共有前に個人情報を削除してください。
    Không có ứng dụng dưới con trỏ|No app under the pointer|指针下没有应用|ポインタの下にアプリがありません
    Đặt con trỏ trên cửa sổ đang dùng để thoát|Point at the active window to quit it|将指针放在当前窗口上才能退出|終了するには使用中のウインドウを指してください
    %@ được bảo vệ, không thoát|%@ is protected and was not quit|%@ 受保护，未退出|%@ は保護されているため終了しません
    Đã thoát %@|Quit %@|已退出 %@|%@ を終了しました
    Sắp thoát %@…|Quitting %@…|即将退出 %@…|%@ を終了します…
    Đã huỷ thoát ứng dụng|Quit cancelled|已取消退出|終了を取り消しました
    """
}
func L(_ key: String) -> String { Language.strings[key]?[Language.current] ?? key }
func fingerName(_ n: Int) -> String {
  ["\(n) ngón", "\(n) finger" + (n == 1 ? "" : "s"), "\(n) 指", "\(n)本指"][Language.current]
}
