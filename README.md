# 排班助手 · iOS

给美甲、美睫、美发等小型工作室使用的单机预约、排班和记账工具。此版本包含预约与冲突检测、服务与技师管理、客户档案、账本、分享卡片、桌面小组件，以及演示用的 StoreKit 购买界面。样例顾客、号码和备注均为演示用途；不包含商业版原始数据。

## 打开与构建

1. 使用支持此项目格式的 Xcode，安装可用的 iOS 模拟器运行时。App 最低系统版本是 iOS 17。
2. 打开 `paiban.xcodeproj`。选择共享的 `paiban` scheme 和一个 iPhone 模拟器。
3. 用 **Product → Run** 启动，用 **Product → Test** 启动三个 XCTest 文件。命令行也可运行（替换模拟器名称）：

```sh
xcodebuild -project paiban.xcodeproj -scheme paiban \
  -destination 'platform=iOS Simulator,name=<已安装的 iPhone 模拟器>' \
  CODE_SIGNING_ALLOWED=NO test
```

小组件与 App 使用相同的演示 App Group。若要在真机独立签名，使用自己的 Team、唯一的 App/小组件标识和 App Group，同时在两个 entitlement 和两处 Swift 配置中保持一致。若要验证购买，先在 Xcode 的 scheme 中选择 `paiban/Configuration.storekit`，只进行本地购买测试。此配置不绑定实际商品。SwiftUI 画布预览默认关闭，可为组件加上编译条件 `PAIBAN_ENABLE_PREVIEWS` 后使用匹配的 Xcode 工具链。

## 项目状态

这是早期版本。Swift 源文件已通过语法检查，完整构建和 XCTest 尚未验证通过。仓库只包含演示数据和本地 StoreKit 测试配置，不包含真实客户数据或生产购买配置。

## 许可证

[MIT](LICENSE)
