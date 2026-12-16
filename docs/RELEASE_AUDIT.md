# JMora 发布候选与验收

正式 Release 只由 GitHub Actions 的 Release 工作流发布；普通 main 提交和推送 tag 都不会发布正式包。Pages 仍独立自动部署。

1. 在 `main` 提升 `pubspec.yaml` 的语义版本后，Release 自动构建候选；只修改构建号不会触发打包。也可在 `main` 手动选择 `candidate`，输入与当前应用版本一致的 tag。Actions 对同一提交格式检查、分析、运行测试，并打包 Android、Windows、Web、iOS 和 macOS，不创建 tag 或 Release。
2. 让测试子代理下载这次工作流产物，在对应平台验证实际运行与全部功能。每个功能组应记录逐功能用例、环境、复现步骤、预期和结果，见 [功能矩阵](FEATURE_MATRIX.md) 和 [验证说明](VALIDATION.md)。只跑单测、构建或冒烟测试不能代替完整验收。使用有授权的测试夹具或测试账号；不在公有证据里放凭据或私人数据。unsigned iOS IPA 需要在允许安装和测试的环境运行；没有可用环境就不能发布。Windows/macOS 签名状况及 Android 的 debug 回退均保留原策略，不能将 debug 包视为商店发布包。
3. 全部通过后，由仓库所有者在仓库 Issue 下写一条**仅含 JSON** 的评论。字段：
   - `sha`：运行的 40 位提交 SHA。
   - `tag`：候选版本（例如 `v1.2.3`）。
   - `candidate_run`、`run_attempt`：GitHub Actions 运行编号和尝试次数，均为数字。
   - `platforms`：以 `android`、`windows`、`web`、`ios`、`macos` 为键。每项包含已测包的 `sha256` 和 `features` 对象；功能组的值为 `{"status":"pass","evidence":"用例记录链接或可复核说明"}`。必填功能组以 [发布校验代码](../tool/release_gate.py) 的 `REQUIRED` 为准。不可用、跳过、失败、证据缺失或版本变化均不能批准。
4. 在同一 `main` 提交运行 Release 的 `publish` 模式，提供 tag、候选 run ID 和评论链接的数字 ID。工作流验证所有者证据和精确提交，下载原候选包并校验全部哈希，再一次性发布。期间若 main 已前进或产物已过期，就重建新候选、重新验收。不会覆盖已有 tag 或 Release。
