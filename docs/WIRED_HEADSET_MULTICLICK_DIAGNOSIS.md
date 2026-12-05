# 有線イヤホンの多重押し — track-ab

対象は開発 main の v1.1.0、`9c81691af02dea4407fc13f98c784e99209e0618`。オーナー報告では Pixel の有線イヤホンで単押しと音量操作は動作し、二度押しと三度押しで曲を変更できない。同じイヤホンで PowerAMP は動作し、Pixel Buds Pro 2 の直接の曲送り・曲戻しも動作する。

## ソースで確認したこと

- 同梱 audio_service の `AudioService.java:855–925` は `MusicMediaDiag` にキー名、action、repeat、eventTime、downTime を記録し、DOWN の種類ごとに分岐する。`eventToButton`（931–942 行）は HEADSETHOOK と MEDIA_PLAY_PAUSE を `MediaButton.media` にし、NEXT/PREVIOUS は専用の値にする。HEADSETHOOK などを時間窓で数える処理はない。
- `AudioServicePlugin.java:643` から Dart に渡ったクリックは `MusicAudioHandler.click`（`lib/music_audio_handler.dart:299–307`）が既定実装に委譲する。`third_party/audio_service/lib/audio_service.dart:3089–3104` では `media` が各クリックで再生・一時停止を切り替え、`next` / `previous` が直接スキップする。
- MEDIA_PLAY と MEDIA_PAUSE は先行分岐で直接処理される（`AudioService.java:872–891`）。PLAY には NEXT/PREVIOUS の後100 ms以内の抑制があり、通知用バイパスキーにも別分岐がある。Bluetooth の直接制御や通知操作を守るには、これらを多重押しの入力に一律に含めないことが必要。

多重押し用の変換がないことは確認した。Pixel が有線操作時に複数の HEADSETHOOK / MEDIA_PLAY_PAUSE を渡すか、PLAY/PAUSE や専用キーに変換するかは未確認。検証環境には接続済みの端末やエミュレーターがなく、ADB デーモンも読み取り専用のホームで起動できなかった。追補の実機観察では二度押しで再生→停止→再生となり、三度押しでも曲は変わらなかった。押下ごとに操作が処理され、多重押しに変換されていない挙動と一致する。オーナー判断によりキー名の logcat 確定を実装着手の条件から外し、実装は別 PR で行う。

## 実機での判定

1. Pixel に v1.1.0 相当のデバッグビルドを入れ、有線イヤホンで複数曲をキューに置く。再生中に `adb logcat -v threadtime -s MusicMediaDiag:D '*:S'` を開始する。
2. 数秒ずつ間隔を空け、単押し、二度押し、三度押しをそれぞれ数回試す。操作回数と観測した再生動作を添え、各操作の DOWN/UP、repeat、eventTime と downTime を残す。別枠で Bluetooth の直接 NEXT/PREVIOUS と通知ボタンも確認する。
3. 有線の独立した DOWN が複数届く場合は、その対象キーだけを数える短い時間窓を検討する。時間窓内の操作間隔を実測し、単押し確定の遅延と、速い三度押しの確定方法を決める。専用 NEXT/PREVIOUS、PLAY/PAUSE の既存分岐、バイパス、100 ms の抑制は維持する。
4. Android が既に NEXT/PREVIOUS に変換している場合は、その転送やコールバックを追う。イベントが一つにまとまる場合は、アプリ側で押下回数を推測できないため、先に入力経路を調べる。
