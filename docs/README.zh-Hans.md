# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> 机器翻译，尚待母语者审校。英文版（[README.md](../README.md)）为原文。

**每次都有新的风景。**

WindowSeat 为你的 Windows 桌面设置动态壁纸（一段循环播放的短视频，例如日落时驶过的火车，或落在湖面上的雪），并自动为你更换。每张壁纸都会先各显示一次，然后才会重复。

> **状态：开发完成。** 版本 1 可在 [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) 和[发布页面](../../../releases)下载。winget 版本正在等待审核。

---

## 你需要什么

- 一台安装了 **Windows 10 或 Windows 11** 的电脑
- **仅在安装时**需要联网。之后一切都可离线使用。

WindowSeat 使用免费应用 [Lively Wallpaper](https://github.com/rocksdanister/lively) 播放视频。如果你没有安装它，WindowSeat 会在 [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) 中打开其页面，供你安装。

## 安装

任选一种方式。三种方式都免费，安装的是同一个应用。

- **Microsoft Store**（最简单）：在 [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) 中打开 WindowSeat，点击**获取**。
- **winget**：打开终端，输入 `winget install SaadAgaria.WindowSeat`。*（正在等待审核，暂不可用。）*
- **下载**：在[发布页面](../../../releases)下载 **`Windowseat-Setup.exe`**，然后双击运行。
  - 如果 Windows 显示“Windows 已保护你的电脑”，请点击**更多信息**，再点击**仍要运行**。新的、还不太知名的应用会出现这个提示。你可以在本页阅读 WindowSeat 的全部代码。

不需要管理员密码。

第一次打开 WindowSeat 时，欢迎界面会问你两件事：

1. **壁纸应该何时更换？**
2. **下载入门壁纸包吗？** 这是一套免费的公有领域壁纸（大小显示在复选框旁边）。该复选框默认不勾选。如果想要这些壁纸，请勾选。如果只想使用自己的视频，请保持不勾选。

点击**开始**，你的第一张壁纸就会出现。

## WindowSeat 应用

在“开始”菜单中打开 **WindowSeat**。所有功能都在一个地方：

- **壁纸**：查看文件夹中的所有壁纸，预览，并立即设置你喜欢的那一张。
- **设置**：选择壁纸何时以及如何更换。
- **查找更多壁纸**：好用的网站和我自己的推荐。
- **关于**：版本、致谢和许可证。

不需要一直开着应用。关闭应用后，壁纸仍会继续更换。

## 选择更换时间

在应用中进入**设置**，然后选择一项：

| 选项 | 效果 |
|---|---|
| **当我唤醒或解锁电脑时** *（默认）* | 开机、唤醒或解锁电脑时更换壁纸 |
| **每天一次** | 每天更换一张新壁纸 |
| **每隔几个小时** | 由你选择间隔的小时数 |
| **仅在我启动电脑时** | 只在登录后更换壁纸 |
| **从不（我自己更换）** | 随时使用**立即更换壁纸** |

如果想暂时停止自动更换，请选择**从不（我自己更换）**。想恢复时，选择你平常用的选项，然后点击**保存**。

## 添加或删除壁纸

- **添加自己的壁纸：**在应用中点击**打开我的壁纸文件夹**，把视频文件（`.mp4`、`.webm`）放进去。WindowSeat 会自动发现它们。
- **删除一张：**从该文件夹中删除它。
- **删除所有入门壁纸：**删除 **Starter pack** 文件夹。
- **稍后获取入门壁纸：**在应用的“壁纸”页面点击**下载入门壁纸**。

## 查找更多壁纸

在应用中打开**查找更多壁纸**，或打开以下页面（英文）：

- [最佳壁纸网站](wallpaper-sites.md)：下载动态壁纸的好去处，以及如何保证安全。
- [我的推荐](my-recommendations.md)：我最喜欢的动态壁纸，每一张都链接到可下载它的页面。

下载一个视频，把它放进你的壁纸文件夹即可。

## 立即更换

- 在应用中或“开始”菜单中点击**立即更换壁纸**，或
- 按 **Ctrl + Alt + W**。

## 无障碍

- 你可以只用键盘使用 WindowSeat 的全部功能。
- 它可与 Windows 讲述人和其他屏幕阅读器配合使用。只用讲述人测试过。
- 它遵循 Windows 高对比度设置，并支持从右到左书写的语言。测试过的是阿拉伯语。
- 它支持 13 种语言。
- 视频预览只用于观看。预览显示的内容都可以通过列表和按钮完成。
- 在任何地方按 **Ctrl + Alt + W** 即可更换壁纸。

## 卸载

打开 Windows 的**设置 → 应用 → 已安装的应用**，找到 **WindowSeat**，点击**卸载**。WindowSeat 会删除它添加的所有内容。Lively Wallpaper 会保留；如果你想删除它，可以用同样的方法。

## 你的隐私

- WindowSeat **绝不会自行连接互联网**。它没有账户、没有广告、没有跟踪，也不检查更新。
- 只有一种情况会联网，而且只在你同意时：从本项目的 GitHub 页面下载入门壁纸包。
- 点击**获取 Lively Wallpaper**会在浏览器中打开 Lively 的 Microsoft Store 页面。WindowSeat 不会替你安装 Lively。
- 入门壁纸包在解压前会用指纹（SHA256）校验。如果不完全一致，就会被删除，因此你得到的只会是我们发布的文件。
- 你的壁纸和设置都保存在你的电脑上。
- 它只以你的用户账户运行，绝不以管理员身份运行。
- 如果你通过 Microsoft Store 或 winget 安装，它们可能会为你更新 WindowSeat。这是 Store 或 winget 的功能，不是 WindowSeat 的。
- Lively Wallpaper 是另一个应用，有它自己的更新检查。详情请见 [Lively 的页面](https://github.com/rocksdanister/lively)。

## 常见问题

**它会拖慢电脑或消耗电池吗？**
当有游戏或全屏应用打开时，Lively 会暂停视频；你也可以在 Lively 的设置中让它在使用电池时暂停。WindowSeat 本身只在更换壁纸时运行大约一秒钟。应用只在你打开它时运行。

**我有两个屏幕，会怎样？**
你可以让所有屏幕显示相同的壁纸，也可以每个屏幕使用不同的壁纸（在设置中选择）。

**可以使用我自己的照片吗？**
可以。只要 Lively 能播放，图片和 GIF 也可以使用。

## 参与贡献

欢迎提交翻译、壁纸建议和错误报告。请参阅 [CONTRIBUTING.md](../CONTRIBUTING.md)（英文）。最简单的帮助方式是检查你自己语言的翻译。

## 致谢

- 由 **Saad Agaria** 制作。
- 壁纸播放由 rocksdanister 的 [Lively Wallpaper](https://github.com/rocksdanister/lively) 提供。
- 入门壁纸包中的每张壁纸都属于公有领域。每张壁纸的作者和来源列在 [`packs/starter/pack.csv`](../packs/starter/pack.csv) 中，以及你的 Starter pack 文件夹里的 `credits.txt` 中。
- 推荐页面上的壁纸属于其创作者，不包含在 WindowSeat 中。

## 许可证

WindowSeat 的代码以 [Apache 2.0 许可证](../LICENSE)发布。致谢信息见 [NOTICE](../NOTICE)。
