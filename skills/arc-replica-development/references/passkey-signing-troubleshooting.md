# 浏览器通行密钥：先核验安装包，再判断是否能申请

适用于用户希望在 Arc Replica 的网页中使用 Mac「密码」里已有的通行密钥。先确认目标网站、凭据和登录要保留在哪个浏览器；用户已经说清楚时不重复询问。不要读取私钥、Cookie 或认证响应。

## 先认弹窗

如果弹窗说「`codesign` 想要使用你的钥匙串中的密钥 `privateKey` 进行签名」，它问的是**是否让签名工具使用某个钥匙串里的开发私钥**，不是请求网站通行密钥。若来自此前的自签实验，点「拒绝」即可，不选「始终允许」，也不要让用户提供钥匙串密码。

## 对实际安装包做只读核验

不要用 `.build` 中的产物或原版 Arc 代替用户正在使用的 Replica。以下命令不需管理员权限，不读取钥匙串：

```sh
app='/Applications/Arc Replica.app'
/usr/bin/codesign --verify --strict --verbose=2 "$app"
/usr/bin/codesign -dv --verbose=2 "$app"
/usr/bin/codesign -d --entitlements - --xml "$app"
if test -f "$app/Contents/embedded.provisionprofile"; then printf 'profile: present\n'; else printf 'profile: absent\n'; fi
```

分别记录：签名完整性、签名类型与团队、签名中 `com.apple.developer.web-browser.public-key-credential` 是否为布尔值 `true`、描述文件是否存在。`valid on disk` 不是授权；文件存在也不能证明 Apple 为这个 App ID 授予了该能力。

本次对 `local.arcreplica.browser` 的实测是：签名完整、`Signature=adhoc`、`TeamIdentifier=not set`、权限键缺失、没有嵌入描述文件。此结论只针对当时的安装包；换包后重新核验。没有观察到系统授权或 GitHub 登录成功。

## 根据结果行动

- **安装包缺少能力，用户没有开发者证书：到这里停止签名排障。** 最终用户不需要持有证书，但需要发布者提供为 Replica 自身 App ID 获批并签名的构建。没有可验证的此类构建时，如实报告阻塞；不要承诺已有下载，不要以换浏览器或换凭据冒充原目标。
- **发布者已有获批材料：** 用 [现有构建脚本](../../../source/scripts/build_app.py) 的 `--provisioning-profile` 和 `--signing-identity` 指定 Apple 签发的 macOS 描述文件和匹配的本机团队签名身份。`DeveloperCertificates` 授权的是签应用的证书，不是要求开发者充当描述文件的 CMS 签发者。[Apple 能力申请入口](https://developer.apple.com/contact/request/macos-browsers-passkeys/)。
- **安装包已具备能力：** 复用设置页读取的系统授权状态。`.notDetermined` 时才由用户点击「申请访问通行密钥」；`.denied` 时检查系统设置；`.authorized` 时直接做网站验收，不要求重复弹窗。详见[凭据与通行密钥](credentials-and-passkeys.md)。
- **正式构建不能启动：** 只读查看对应启动时间的 `amfid` / `taskgated-helper` 日志。历史实验的 `-424` 表示临时签名携带了受限权限，`-413` 表示未找到匹配描述文件，`signature not trusted` 表示描述文件签名被拒。这些是不同线索，不保证总是结伴出现。一般证书链检查成功不能替代系统对该应用和 profile 的判定。

不要生成或信任自签根、仿造 Apple 或原版 Arc 的身份、修改系统信任库或重启安全守护进程。若有历史实验遗留，清理应独立征得授权，逐一核对证书指纹及所在钥匙串；不能按「Apple Root CA」等显示名称删除。

## GitHub 同标签页验收

用户若限定「仅用 Mac 上已有的 GitHub 通行密钥，登录保留在当前 Replica 标签页」，就在该标签页打开 `https://github.com/login`，确认尚未登录后选择通行密钥，由用户确认系统认证。**GitHub 接受认证，且同一 Replica 标签页进入已登录状态**，才报告成功。不要为了测试清除用户的日常会话。只读包检查、出现系统面板、密码回填、Safari/原版 Arc 登录或 `gh` 授权都不满足该条件；受阻时写清停在哪一步。
