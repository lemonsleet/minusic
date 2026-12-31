# 验收证据索引：`holographic_ring` 开源包与 minusic 外部接入

- **对应功能/问题**：光学玻璃环与免麦克风离线节拍律动合并为 MIT 开源 Flutter 插件包 `holographic_ring 0.1.0`，并由 minusic 通过外部包依赖引入（替换原内嵌 `HolographicChargingRing`）。
- **任务 / 规格编号**：`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`（`docs/superpowers/specs/2026-12-31-holographic-ring-open-source-package-design.md`）。
- **实施与验证报告**：`docs/qa/reports/2026-12-31-holographic-ring-pkg.md`（含完整命令、实测表、ANR 根因、归档回退与未测项）。
- **本索引生成时间**：2026-12-31 21:22:21（Asia/Shanghai）；证据采集时间窗口：2026-12-31 15:20–21:15（UTC+8）。
- **Git 基线**：
  - 开源包仓：`E:\deepseek-harness\work-workspace\holographic_ring`，分支 `feat/initial-plugin`，最终 HEAD **`52d66ca`**（`52d66ca3cf6dd56af7361f3ece66621d7dd47bee`），无 remote，仅本地 commit 未 push。
  - minusic worktree：`E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`，分支 **`feat/player-holographic-ring-pkg`**（基点 `21f04eb`），仅本地 commit 未 push。

## 测试环境与版本

- **设备**：Xiaomi 12 Pro `2201122C`（代号 `zeus`），Android 15（API 35），系统 `AQ3A.250226.002`，屏幕 override `1080×2400`、density `420`，渲染后端 Impeller（Vulkan，Adreno 730）。
- **构建工具链**：Flutter `3.50.4` / Dart `3.14.4`，JDK 21，Gradle（`GRADLE_USER_HOME` 指向项目专用缓存目录），Android SDK build-tools `36.0.0`。
- **被测包版本与包名隔离**：
  - 开源包 `holographic_ring 0.1.0`，独立示例包 `com.lemonsleet.holographic_ring_example`（profile，无 `RECORD_AUDIO`）。
  - minusic `0.2.0+9`，真机测试全部安装在隔离包 **`com.lemonsleet.minusic.ringdemo`**（profile，加 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo`）。
  - 签名 release 构建（包名 `com.lemonsleet.minusic`）**仅构建并用 `aapt`/`apksigner` 离线核验权限与证书，本会话从未安装到正式包**。

## 关键阅读说明（避免误读数据口径）

1. **审查前真机 vs 审查后 PC 门禁**：真机测试（`stage1_*`、`stage2_saf_*`、`stage2_player_*`、`demo_*`、`thermal_*`）全部在**代码审查修复前**的包构建上完成（包侧 `a3134af`/`cfb4b49` 代码基线）。审查修复提交 `52d66ca` 修改了 Pigeon（新增 `getAudioFileStat`）、缓存文件名/`uriHash` 算法（改 32 位 FNV-1a）和量化取整（`roundToInt`），**未重新装机做真机回归**；`pkg_gate_*`、`stage2_gate_*` 与 release 权限/证书核验均为 `52d66ca` 上的真实 PC 门禁结果。
2. **SAF 缓存哈希前后两套值均真实**：真机 SAF 证据 `stage2_saf_verified_summary.json` 记录的是旧 64 位 FNV 格式（文件 `-603c1e59e3c336db-6119211114d8b50b.v1.bin`，`uriHash=d8302bd0e1e73e8f`）。在 `52d66ca` 下同一 SAF 曲目（trackId `track-e3887746560711148a24502d68daf9a8`，URI `content://com.android.providers.downloads.documents/document/msf%3A1000002146`）对应的新文件名为 `383bdaa5bcbbaee11357e337eb762875.v1.bin`、新 `uriHash` 为 `b0d16b8f52fde5f9`。原始真机 JSON 未做任何篡改。
3. **温控供电口径**：双模式温控全程 USB 连接供电（`usb_or_ac_powered_all=true`）、电量 97% 未变，固定亮度 21（手动模式 0），每轮前熄屏冷却 180s；电池温升目标 ≤0.8°C、稳态 GPU 目标 ≤48°C 均满足。阶段一早期温控 CSV 脚本设亮度 128（实测 Δ-0.5°C / GPU 峰值 47.2°C），与阶段二亮度 21 分开标注。
4. **正式包基线变化（外部操作）**：19:31:29 本会话清理并释放设备锁时正式包为 `versionCode=9` / `lastUpdateTime=2026-12-30 16:54:27`（见 `device_cleanup_summary.json`）。20:31:47 与 20:59:20 正式包被**外部 ADB shell 会话**安装 debug 包覆盖（伴随 `installer_clear_app_data_caller` 清数据、`firstInstallTime` 重置），非本会话操作，本会话未回滚；只读证据见 `formal_package_external_reinstall_observation.json`。
5. **未通过项如实保留**：额外自加的 `flutter test --platform chrome`（非 SPEC 门禁）在本机 iframe 执行停滞超时（exit 1，`pkg_web_chrome_smoke_env_stall.txt`），不计为通过；Web 结论仅限 `flutter build web` 编译通过。

## 逐文件清单与 SHA-256

以下 SHA-256 由 Python 直接读取磁盘原始字节计算（未经 PowerShell 字符串管道，避免脱敏或编码转换），覆盖本目录除 `README.md` 自身外的全部文件。

| 文件 | 字节数 | SHA-256（大写） | 来源 / 用途 | 结果或说明 |
|---|---:|---|---|---|
| `code_review_and_disposition.md` | 5827 | `4F7E284252C462323049A7CD34717E906D64B59CC793A9EF2AFAE701194A6287` | 独立只读代码审查发现与逐项 TDD 处置说明（`52d66ca`） | 1 Critical + 3 Important 全部修复；Minor 逐项处置记录 |
| `demo_bpm_120_selected.png` | 2677093 | `B8279D66CAB4FCD971CF19A0AF16029063A618CAF526CC9161327D2FF492CA83` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_bpm_160_selected.png` | 2668123 | `655CC78B376784BBD23D03DA1BC83A07AF1B86A6226CC4FA133952BE268D37CC` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_bpm_90_selected.png` | 2687789 | `E5890B5E88D2B32497B41691630A3EA2858F5FBD9CB67E2ECA8C1891424225C3` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_bpm_beatwave_selected.png` | 2683410 | `BF4A67EA8E6B99BD2B7BDF60456062CE6674D49D4D755278767112C91CAC72F8` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_bpm_smooth_selected.png` | 2666365 | `1C4AF8627E26A3CF34483B512898B38E6185197FFAE6D1D3C35A1014E64B3C70` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_off_retest_and_wake_log.txt` | 988 | `5080AA57114AA1F9EA5E2BC2A6EEFCA3FE6F8F394B1FD0A677CF79FBD06F78D4` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_three_state_result.json` | 1653 | `862ADF0FCD7D2C5A0F960E61238A936F3F5ACED6399558F48097A64A88DD397C` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `demo_three_state_verify.txt` | 1240 | `42886446FBC5F0B9B7C315A4DC5A7A09E7DDA13AE6D586854559C70283E6EE1A` | 阶段二 Demo profile（`.ringdemo`，`main_ring_demo.dart`）三态与 BPM 切换验证证据 | selected 语义验证通过（详见实施报告 §5.2） |
| `device_cleanup_summary.json` | 610 | `C675A60B4DC776596E9AE4EF9E8320BCCFFF49F076155EEC43D86F81E62C2C11` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `formal_package_external_reinstall_observation.json` | 32122 | `55D992D622DCEBDF282F3B55B693BD00B8F80ED11127DE7270E8B4F726958B41` | 正式包 `com.lemonsleet.minusic` 被外部 ADB 会话覆盖安装的只读取证 | 只读 `dumpsys package` / `logcat` / `settings get`；非本会话操作，本会话未回滚 |
| `pkg_final_example_profile_build.txt` | 616 | `17E3820D53D954B6FB3B6B8214D30ED02305BDD0858D2F82C4421B0D703C5131` | `example/` 下 `flutter build apk --profile`（52d66ca，标准 FlutterPlugin 自动注册） | exit 0，Built app-profile.apk（85,856,040 B） |
| `pkg_gate_analyze.txt` | 97 | `EB70F8FA9A079784B244E60746059CD04454EF525FF7638F5A3FC4753D310C15` | 包根 `flutter analyze`（52d66ca） | exit 0，No issues found! |
| `pkg_gate_analyze_example.txt` | 96 | `38DA3D1037025997C8777CDB5DF669FBF0C4917AE735ED50A4437DDF36983950` | `example/` 下 `flutter analyze`（52d66ca） | exit 0，No issues found! |
| `pkg_gate_exit_codes.txt` | 277 | `8A99DC2D318174E02510072271ECF94EFA4195E0B0C66247DAB91952CE52258F` | 包阶段一 PC 门禁与 Web 构建退出码汇总（精确 HEAD 52d66ca） | 退出码文件（head_before=52d66ca、status_after_count=0） |
| `pkg_gate_flutter_test.txt` | 7344 | `915885C8FF2D6E05BA1763AD33360D910743C7BDB13B913DC2693D621DE6DC74` | 包根 `flutter test --concurrency=1`（52d66ca） | exit 0，41/41 All tests passed! |
| `pkg_gate_format_check.txt` | 48 | `5B28B6C45EA63222DA832B56A7D7232F1192B708D7EA20C171F874D756FA30D8` | 包 `dart format --output=none --set-exit-if-changed ...`（52d66ca） | exit 0，0 changed |
| `pkg_gate_format_write.txt` | 48 | `00710C63EDD0F24E4E2578A609E5D6082288870FB2B2F88EEAC55B27B2E94C37` | 包 `dart format lib test example/lib pigeon tool`（52d66ca） | exit 0，25 files |
| `pkg_gate_kotlin_test.txt` | 11897 | `FC9B34E18D06D79380F4A2BCF875DF974E65BA0500686CA6DEB16354C73E0EB3` | `example/android` 下 `gradlew.bat :holographic_ring:testDebugUnitTest`（52d66ca） | exit 0，BUILD SUCCESSFUL（8 tests / 0 fail / 0 skipped） |
| `pkg_web_build_green.txt` | 1094 | `3A9D28246B7CE6011CFC0F69D28C53D36C54CE2A5E83562594A9BC09FB6BCA20` | 独立临时 Web 工程引用包 `52d66ca` 执行 `flutter build web` | exit 0，dart2js 与 Wasm dry run 均通过，Built build/web |
| `pkg_web_chrome_smoke_env_stall.txt` | 3783 | `7430783701535F308AD0BED4951EAAB972B23C263C448B116982A13E2226036B` | 额外自加 `flutter test --platform chrome`（非 SPEC 门禁项） | 未通过（exit 1）：本机 Chrome iframe 执行停滞超时（Iframe JS Execution Stalled），如实留存 |
| `postfix_build_artifacts.json` | 2154 | `926E2D5895BB9242F076C90FA8A9B52A92E40DD234CB375DC470F3F4C348D796` | 审查修复后（包 `52d66ca`）构建产物字节数、SHA-256 与装机状态清单 | 4 个 APK 均未安装到任何设备 |
| `pre_commit_analyze.txt` | 97 | `65079FAC9761EBDF45554A4EE37A57E1B08F6B7421E880059640AAC1D36A9583` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `pre_commit_flutter_test.txt` | 300531 | `6614AB7836D8EFE3A035354BA9DC96CBDC17298191C9E3CCCCA48E910C89E07B` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `pre_commit_fmt_check.txt` | 49 | `27B6FDDF791EB856C3B709FFE40048F70187F23CCA75251DB7A19E4DF15B25A2` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `pre_commit_gate_exit_codes.txt` | 133 | `6DE154449EB02B2C79C9268AFD63CC6E814FD3541D20B1557B60D93F1A0EECFF` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `pre_commit_validate_design.txt` | 83 | `DBBC7EEBD3D7AE2BEEDE35684A4F7DCEB9FFA8A8E84F6CDB33A9207CC3351DBC` | 设备清理收尾记录 / minusic 提交前新鲜门禁证据 | 通过 / 原始记录 |
| `review_red_tests.txt` | 8718 | `DA4D0E7657F09486A58F2E2037C95D799A7D0AC1DBF11A59F5312C37B9504530` | 审查修复前新增回归测试红灯证据（缓存文件名/真实 size/mtime/requestId/UI 重置） | exit 1：4 项新断言按预期失败（TDD RED） |
| `review_web_build_red_before_fix.txt` | 2744 | `6B65C81D78432282C798D78E773C15E51D78A39654ACC80593CA69350233C092` | 审查修复前主入口在临时 Web 工程 `flutter build web` 红灯证据 | exit 1：dart2js 报 64 位整数字面量无法精确表示（Critical 复现） |
| `stage1_double_tap_preview.txt` | 334 | `AA0E8B59A37E9E3BDB8469F4A4BE3EA78A58283D79608AC1F2215B79DD4D2D18` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_pure_preview_beatwave.png` | 1486491 | `994598713ECA9A06EE1EADF7FC2365DBC03E3C8A5F1C498E713EADED4925535D` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_pure_preview_smooth.png` | 1491359 | `92313390027E5B2BA1FEFDDBFF2D3F9B66CFAF4152528CACB228F46A95D6EB2A` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_real_song_analysis_progress.txt` | 1208 | `03728721BD3725345F4372AD18FE55EE86BB7FE392F122FC133E1EA278B8C0BC` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_real_song_beat_rate.txt` | 379 | `A527CA27E109187ABDFAC3313B718FF9AD49228C0A511629713EA8200AB7C16F` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_real_song_beatwave_1.png` | 1342526 | `D20750F520ED5B59AB1662D9E79A995F5EDF0E28D046E43308AEDA3FC9A0B3D4` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_real_song_seek_check.txt` | 217 | `E8E267D71FF6A0BED0BBAC5DE0AA0B6AFD7E6FBF8071BE9EDD7A33B8D1EA92C0` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_real_song_smooth_1.png` | 1347646 | `D35EC3BD5720160BC833509A4300A195F58B3AF2CCE3D8293E73CE5FF7ABFBA3` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_ring_pixel_diff_metrics.txt` | 174 | `2267B40CECF3908B5ADB83F64783B269817BF0F608442F20584ACCC83FDE1B51` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_semantics_check.txt` | 77 | `638277BF2E9A9278435194F2D78324B443511B0A995D9E9E24FD9331FE340044` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_semantics_panel_visible.xml` | 8668 | `B140467A064DE89E858451527DD2CFA1E4EA86DBC18DBBC49A559D922F46408B` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_semantics_static.xml` | 8667 | `0639D915253221E85BBA731DE1BA417FD7EA3E1447DE1EF6C0C6E14C0B6165CB` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_thermal_beatwave_120s.csv` | 281 | `BA61DC419C978F8146ABB7A0E31DE7E20D625AE721C66CDAB613B5216789669B` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_ui_hidden_verified.xml` | 3986 | `FDB1CEC626DAD57908B5A4327A6DE44215C1DB831390F3048F1CA0585921C9DF` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_ui_panel_restored.xml` | 3986 | `E2BE659ECEFE7F9729461E925AD699FFE0EC8BDAF78391742D093EDF8B8B7369` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_ui_pure_preview.xml` | 3986 | `FCFF858364D50CDC602183644631C23199A84A284B4F180E9259B026493631A4` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage1_warm_cache_verify.txt` | 216 | `43828AC72340B1DDBC953945073F9D22AB1E7298EDFFD691872A4CF5DF548704` | 阶段一 example 真机验证证据（审查修复前构建，`com.lemonsleet.holographic_ring_example`） | 实测通过 / 原始记录（详见实施报告 §4） |
| `stage2_all_caches_parsed.json` | 3837 | `CBEA646875CC1020C0495EB0241C1BD83A3093FE3A2D8BC5D67B505DCC190C69` | 阶段二 SAF `content://` 离线节拍验证证据（审查修复前构建，含旧格式 FNV-1a-64 uriHash） | PASSED（BPM 119.9998，conf 0.8406，uriHash 匹配） |
| `stage2_apksigner_cert_compare.txt` | 234 | `D72372F7942CCC1CBE70E8428001C5DCBBCD027A81337B8255D2A3F3FDBAA24D` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_gate_analyze.txt` | 97 | `484C7E0F0F44CCCFFF40E984ADB04EA825349D056E94869B0944CD5C9A203FCD` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_exit_codes.txt` | 145 | `BF9307E88FFB8A8001C6785DC265243D3B08CB5F7D71B5AC559B9EBEB6481C49` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_flutter_test.txt` | 327757 | `9B52662BF108D574E02BA161AE7CF5BE3EEACB4DCEFF0563708924A142F76FAE` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_format_check.txt` | 49 | `F78C6EFEB896B38F8B3CEBE990448A49298FE395B38F2EF4CF8166C21788E6A5` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_format_write.txt` | 49 | `A9E0C4617B5DBD24A8C61741240CABA891C5A9AF97D47937BE02C774D1CA0184` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_kotlin_test.txt` | 20326 | `D5CA68A86F197A70541A82BDF83A5934B2AB78CEC5790611D96E509EB4E4E33E` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_profile_demo_build.txt` | 1370 | `4E584007D441696E8319B08FDEBA71059765EF225FC61209BC9E0AEA6509BAAD` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_profile_player_build.txt` | 1371 | `FFB6AE6C31036F6170E0506F77F61D90230DC451BA0449DAC9DCA7C214932B96` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_pub_get.txt` | 1138 | `8C86EA1391723B30797B65483D9C0CB8927891513DC5B751BCC10D4D35FB9BA6` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_release_build.txt` | 1370 | `977EDA1A3C1C8C53B2CFD2761BDDE121B4F9AEEA70190900BE6C19432AFA0D1F` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_gate_validate_design.txt` | 83 | `DBBC7EEBD3D7AE2BEEDE35684A4F7DCEB9FFA8A8E84F6CDB33A9207CC3351DBC` | 阶段二 minusic PC 门禁与构建日志（包 `52d66ca` + minusic 工作树） | exit 0 / PASS |
| `stage2_player_playing_a.png` | 523351 | `2C527EB514D1EE20A2C1870CF74F5617392319CCFEDAA79F9635CE4A1049C169` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_player_playing_b.png` | 522694 | `980014DA34DF9EEC63EDBEB9FB042FD2571848E8BBDF25B7F5A5C8B0F58A22E5` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_player_ring_seek_recheck.json` | 880 | `19EBCD59597790378F41EB3DE16B59D793F40D42069A8CB469B58B7C45AFEAB7` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_player_ring_seek_recheck.txt` | 1363 | `D3A75D6C6C00024D1E6EFF8B77A73AC077D35AD784866555C7725F4B58BFFE00` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_release_permissions_d7.txt` | 658 | `54B51E7B439E9715FD530A09A3C14A4601E2FDEB946F6BECE43D551BE006AC5C` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_release_permissions_new.txt` | 658 | `54B51E7B439E9715FD530A09A3C14A4601E2FDEB946F6BECE43D551BE006AC5C` | 阶段二完整播放器真机交互或 release 权限/签名校验证据 | 通过 / 原始记录（详见实施报告 §5.1、§3.2） |
| `stage2_saf_playing_player.png` | 516152 | `CF49231ADDB8ACAD538514A5ABCD028455BE3ACB6F9678CAA5F825407402CA3B` | 阶段二 SAF `content://` 离线节拍验证证据（审查修复前构建，含旧格式 FNV-1a-64 uriHash） | PASSED（BPM 119.9998，conf 0.8406，uriHash 匹配） |
| `stage2_saf_search_results.png` | 163593 | `EAA46A51D7927CB466C2C2F2740509252952F6DC42CA43865CCEA1E18EFD4B27` | 阶段二 SAF `content://` 离线节拍验证证据（审查修复前构建，含旧格式 FNV-1a-64 uriHash） | PASSED（BPM 119.9998，conf 0.8406，uriHash 匹配） |
| `stage2_saf_verified_summary.json` | 1884 | `3AC355205348F29078E125AB0BA3B3735ACC80B4210107A5624782D14545830B` | 阶段二 SAF `content://` 离线节拍验证证据（审查修复前构建，含旧格式 FNV-1a-64 uriHash） | PASSED（BPM 119.9998，conf 0.8406，uriHash 匹配） |
| `thermal_beatWave_120s.csv` | 499 | `DC95C6C4F5CD4C4C5CDED234F06442BD1027FF9B48C5226BD4C41704AAF38A0C` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |
| `thermal_beatWave_clean_end_a.png` | 3360837 | `96C8087CD1BDB7ED216A21605386BE3E95572D70FC7188DCE59E82AD97E75497` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |
| `thermal_smoothTempo_120s.csv` | 499 | `D766E27D7E2F828F84B9DC1C0C3477C001E940D131F343A7254922361640F22F` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |
| `thermal_smoothTempo_clean_end_a.png` | 3356934 | `393E0C342FC4819DC6A041F235DDB647B557EC8419299F8ADBB5263364761E85` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |
| `thermal_summary.json` | 3955 | `68E8DCA8BE777607F7CB8EEB8F5C9E0982CC8F4D422106FE478E23CFAED36862` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |
| `thermal_two_modes_run.txt` | 5360 | `F1442FCA1D4199D89A68F9A5215C731BE4AF0C0F8654B894139DE12E8DAF7CA3` | Demo profile 双模式 120s 纯净视图 30 FPS 温控证据（亮度 21、每轮前熄屏冷却 180s、USB 供电） | 全部达标（电池 Δ+0.1/+0.2°C，稳态 GPU 峰值 41.7/41.0°C） |

