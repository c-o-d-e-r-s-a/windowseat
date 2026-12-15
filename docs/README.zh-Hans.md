# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> 机器翻译，尚待母语者审校。英文版（[README.md](../README.md)）为原文。

**每次打开笔记本电脑，都有新的风景。**

WindowSeat 为你的 Windows 桌面设置动态壁纸（一段循环播放的短视频，例如日落时驶过的火车，或落在湖面上的雪），并自动为你更换。每张壁纸都会先各显示一次，然后才会重复。

> **状态：开发中。** 现在还不能安装。本页介绍 WindowSeat 将如何工作。

---

## 你需要什么

- 一台安装了 **Windows 10 或 Windows 11** 的电脑
- **仅在安装时**需要联网。之后一切都可离线使用。

WindowSeat 使用免费应用 [Lively Wallpaper](https://github.com/rocksdanister/lively) 播放视频。如果你没有安装它，安装程序会从官方来源为你获取。

## 安装

1. 在[发布页面](../../../releases)下载 **`Windowseat-Setup.exe`**。
2. 双击运行。
   - 如果 Windows 显示“Windows 已保护你的电脑”，请点击**更多信息**，再点击**仍要运行**。新的、还不太知名的应用会出现这个提示。你可以在本页阅读 WindowSeat 的全部代码。
3. 选择**壁纸何时更换**。
4. 如果想要一套现成的免费壁纸，请保持勾选**“下载入门壁纸包”**（大小显示在复选框旁边）。如果只想使用自己的视频，请取消勾选。
5. 点击**安装**。

就这么简单。不需要管理员密码。

## 选择更换时间

在“开始”菜单中打开 **WindowSeat 设置**，然后选择一项：

| 选项 | 效果 |
|---|---|
| **每次我回到电脑前时** *（默认）* | 开机、唤醒或解锁电脑时更换壁纸 |
| **每天一次** | 每天更换一张新壁纸 |
| **每隔几个小时** | 由你选择间隔的小时数 |
| **仅在我启动电脑时** | 只在登录后更换壁纸 |
| **从不（我自己更换）** | 随时使用**立即更换壁纸** |

## 添加或删除壁纸

- **添加自己的壁纸：**在设置中点击**打开我的壁纸文件夹**，把视频文件（`.mp4`、`.webm`）放进去。WindowSeat 会自动发现它们。
- **删除一张：**从该文件夹中删除它。
- **删除所有入门壁纸：**删除 **Starter pack** 文件夹。
- **稍后获取入门壁纸：**在设置中点击**下载入门壁纸**。

## 查找更多壁纸

在设置中点击**查找更多壁纸**，或打开以下页面（英文）：

- [最佳壁纸网站](wallpaper-sites.md)：下载动态壁纸的好去处，以及如何保证安全。
- [我的推荐](my-recommendations.md)：我最喜欢的动态壁纸，每一张都链接到可下载它的页面。

下载一个视频，把它放进你的壁纸文件夹即可。

## 立即更换

- 在“开始”菜单中点击**立即更换壁纸**，或
- 按 **Ctrl + Alt + W**。

## 卸载

打开 Windows 的**设置 → 应用 → 已安装的应用**，找到 **WindowSeat**，点击**卸载**。WindowSeat 会删除它添加的所有内容。Lively Wallpaper 会保留；如果你想删除它，可以用同样的方法。

## 你的隐私

- WindowSeat **绝不会自行连接互联网**。它没有账户、没有广告、没有跟踪，也不检查更新。
- 只有两种情况会联网，而且只在你同意时：
  - 在你没有 Lively 时安装它；
  - 从本项目的 GitHub 页面下载入门壁纸包。
- 入门壁纸包在解压前会用指纹（SHA256）校验。如果不完全一致，就会被删除，因此你得到的只会是我们发布的文件。
- 你的壁纸和设置都保存在你的电脑上。
- 它只以你的用户账户运行，绝不以管理员身份运行。
- Lively Wallpaper 是另一个应用，有它自己的更新检查。详情请见 [Lively 的页面](https://github.com/rocksdanister/lively)。

## 常见问题

**它会拖慢电脑或消耗电池吗？**
当有游戏或全屏应用打开时，Lively 会暂停视频；你也可以在 Lively 的设置中让它在使用电池时暂停。WindowSeat 本身只在更换壁纸时运行大约一秒钟。

**我有两个屏幕，会怎样？**
你可以让所有屏幕显示相同的壁纸，也可以每个屏幕使用不同的壁纸（在设置中选择）。

**可以使用我自己的照片吗？**
可以。只要 Lively 能播放，图片和 GIF 也可以使用。

## 致谢

- 壁纸播放由 rocksdanister 的 [Lively Wallpaper](https://github.com/rocksdanister/lively) 提供。
- 入门壁纸包中的每张壁纸都属于公有领域。每张壁纸的作者和来源列在 [`packs/starter/pack.csv`](../packs/starter/pack.csv) 中，以及你的 Starter pack 文件夹里的 `credits.txt` 中。
- 推荐页面上的壁纸属于其创作者，不包含在 WindowSeat 中。

## 许可证

WindowSeat 的代码以 [Apache 2.0 许可证](../LICENSE)发布。
