# 搜狗锁（菜单栏常驻）

目标：强制保持当前输入法为搜狗（持续监控 + 发现变更立即切回）。

## 构建

在仓库根目录执行：

- 构建并生成 `.app`：`cd SogouEnforcer && ./build_app.sh`
- 产物路径：`SogouEnforcer/out/搜狗锁.app`

## 运行

- 直接运行：`open SogouEnforcer/out/搜狗锁.app`
- 运行后会出现菜单栏图标“搜狗锁”

## 开机自启动（LaunchAgent）

- 安装并启动：`cd SogouEnforcer && ./install_launch_agent.sh`
- 卸载：`cd SogouEnforcer && ./uninstall_launch_agent.sh`

日志：
- `~/Library/Logs/local.sogou.enforcer.out.log`
- `~/Library/Logs/local.sogou.enforcer.err.log`

## 注意事项

1. 这个程序通过 macOS 的 TIS（Text Input Source）API 选择输入源，目标 ID 写死为：
   - `com.sogou.inputmethod.sogou.pinyin`
   - `com.sogou.inputmethod.sogou`

2. 你需要先在系统设置里启用/安装好搜狗输入法，否则程序会在日志里提示“未找到目标输入法”。

3. 如果你开启了“输入法快捷键”频繁切换，本程序会不断抢回搜狗（这就是 A 模式“强制”的预期行为）。

4. 首次运行可能被 Gatekeeper 阻止：
   - 系统设置 → 隐私与安全性 → 允许打开

5. 如果你希望把图标/名称/频率/目标输入法 ID 做成可配置，我也可以继续改成可配置版本（例如读取 `~/Library/Application Support/.../config.json`）。
