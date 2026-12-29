# Sing-box-yg · Holy-Fak 自用分支

[Holy-Fak/sing-box-yg](https://github.com/Holy-Fak/sing-box-yg) 是基于甬哥的 [yonggekkk/sing-box-yg](https://github.com/yonggekkk/sing-box-yg) 修改的个人自用分支。主要改动集中在 VPS 脚本 `sb.sh`，保留原有协议，新增 **NaiveProxy（HTTP/2 和 HTTP/3）**、自动申请和续期证书，以及可选的 Sing-box 内核每周自动更新。

## VPS 一键脚本

在 Linux VPS 上以 root 身份运行以下任一命令，均从本分支的 `main` 下载 [sb.sh](https://raw.githubusercontent.com/Holy-Fak/sing-box-yg/main/sb.sh)。

**curl**

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Holy-Fak/sing-box-yg/main/sb.sh)
```

**wget**

```bash
bash <(wget -qO- https://raw.githubusercontent.com/Holy-Fak/sing-box-yg/main/sb.sh)
```

首次运行选 **1** 安装，之后输入 `sb` 打开菜单。菜单顶部会显示 **Holy-Fak 自用分支** 和脚本版本。已安装原版的用户可先运行上方命令，再选 **7** 将 `sb` 快捷命令更新为本分支。

| 菜单 | 功能 |
| --- | --- |
| **7** | 更新本分支的管理脚本 |
| **8 → 4** | 开关每周一次的内核自动更新 |
| **16** | 查看分支说明、一键命令和原项目教程 |
| **17** | 启用或管理 NaiveProxy |

## Sing-box 内核自动更新

在菜单 **8 → 4** 开启或关闭自动更新，默认关闭。开启后按服务器本地时间 **每周一 04:00** 检查一次官方正式版。该开关只更新 Sing-box 内核，脚本仍通过菜单 **7** 手动更新。

服务已停止或没有更高版本时会跳过。更新前校验下载包的 SHA-256，并用新内核检查当前配置。检查失败会保留原内核，重启失败会尝试回滚。日志保存在 `/etc/s-box/core-update.log`。如需固定版本，请关闭自动更新。

## 启用 NaiveProxy

安装 Sing-box 后选择 **17**，输入一个指向本机的域名，例如 `proxy.example.com`，无需填写证书路径、用户名或密码。

1. 请确保域名的 A 和 AAAA 记录只指向本机可访问的地址。若使用 Cloudflare，请选择“仅 DNS”。公网 TCP 80 需放行并保持空闲，供 Let's Encrypt 的 HTTP-01 验证使用。
2. 脚本通过独立的 acme.sh 申请证书。首次启用默认同时提供 **HTTP/2 和 HTTP/3**，共用域名、证书和端口号。优先选择 443，如果 TCP 或 UDP 已被占用，会选择两者都空闲的高位端口。请在防火墙和安全组放行所选端口的 TCP 和 UDP。
3. 菜单 **17 → 4** 显示各协议的分享链接和二维码。用户名为 `naive`，密码使用本机的统一 UUID。菜单 **9** 可刷新聚合、Sing-box 和 Mihomo 订阅。请使用支持 Naive 出站的 [Sing-box 1.13+](https://sing-box.sagernet.org/configuration/outbound/naive/) 或 [Mihomo](https://wiki.metacubex.one/config/proxies/naive/)，妥善保存含凭据的链接。
4. 菜单 **17 → 5** 可切换模式。旧版 TCP 节点保留 HTTP/2，选 **17 → 5 → 1** 即可增加 HTTP/3。若提示端口占用，可先通过 **17 → 2** 更换端口。切换后请在客户端刷新订阅。

| 模式 | 监听协议 | 分享链接 | 订阅节点前缀 |
| --- | --- | --- | --- |
| 1 双协议（默认） | TCP 和 UDP | 两种链接 | 两个节点 |
| 2 仅 HTTP/2 | TCP | `naive+https://` | `naive-h2-` |
| 3 仅 HTTP/3 | UDP（QUIC） | `naive+quic://` | `naive-h3-` |

每天凌晨 3 点时段检查续期，日志在 `/etc/s-box/naive-acme/renew.log`。停用后移除续期任务并保留证书缓存，完整卸载时一并删除。

运行 `bash tests/naive.sh` 可在 Linux 上离线测试。需要支持 QUIC 和 Naive 出站的 Sing-box 1.14、jq、OpenSSL、ss、Python 3 和 PyYAML。测试在临时目录中模拟签发证书，通过本机 HTTP/2 和 HTTP/3 节点分别转发请求。

## 原项目功能与教程

以下教程和截图来自原项目。NaiveProxy 和内核自动更新的操作以上方本分支说明为准。分享链接和订阅配置在本机生成。

----------------------------------------------------------------
#### 推荐推广：极简 + 轻量 + 快速的多协议的ArgoSBX脚本，请移步到[ArgoSBX脚本项目](https://github.com/yonggekkk/argosbx)

--------------------------------------------------------------

### 原版 VPS 脚本的五种协议

* 支持人气最高的五大协议：Vless-reality-vision、Vmess-ws(tls)/Argo、Hysteria-2、Tuic-v5、Anytls

* 支持纯IPV6、纯IPV4、双栈VPS，支持amd与arm架构，支持alpine系统，推荐使用最新的Ubuntu系统

* 小白简单模式：无需域名证书，回车三次就安装完成，复制、扫描你要的节点配置

#### 相关说明及注意点请查看[甬哥博客说明与Sing-box视频教程](https://ygkkk.blogspot.com/2023/10/sing-box-yg.html)

#### 视频教程：
[SSH连不上？使用VPS内置SSH，配合一键功能化脚本命令，小白也能快速搭节点！（Racknerd等所有VPS通用）](https://youtu.be/vhqPG9h8PB4)

[Racknerd VPS：小白自建最强翻墙代理协议组合方案；高速、稳定、无视IP被封；解决Google gemini无法使用问题](https://youtu.be/aGEmCu503V8)

[🥇搭建代理9大问题排行榜：第4名全网99%的人被误导！第1名每个人都被折腾到爆！](https://youtu.be/pJwJBqBkcfw)

[🥇2025年度代理协议"拉到夯"综合排名](https://youtu.be/IoFtykGXDao)

[Sing-box精装桶小白一键脚本（一）：配置文件通吃SFA/SFI/SFW三平台客户端，Argo隧道、双证书切换、域名分流](https://youtu.be/QwTapeVPeB0)

[Sing-box精装桶小白一键脚本（二）：纯IPV6 VPS搭建，CDN优选IP设置汇总，全平台多种客户端一个脚本全套带走](https://youtu.be/kmTgj1DundU)

[Sing-box精装桶小白一键脚本（三）：自建gitlab私有订阅链接一键同步推送全平台，WARP分流ChatGPT，SFW电脑客户端支持订阅链接](https://youtu.be/by7C2HU6-fU)

[Sing-box精装桶小白一键脚本（四）：vmess协议CDN优选IP多形态设置(详见说明图)](https://youtu.be/Qfm8DbLeb6w)

[Sing-box精装桶小白一键脚本（五）：集成oblivion warp免费vpn功能，本地WARP+赛风VPN切换分流(30个国家IP)](https://youtu.be/5Y6NPsYPws0)

[Sing-box精装桶五合一脚本重磅更新（六）：新增AnyTLS协议；本地IP订阅自动同步更新，通吃Clash/Mihomo、Sing-box与聚合节点](https://youtu.be/LF0-n6-Z6kI)

### VPS 快捷命令

一键快捷命令现实本地IP订阅：```printf '3\n8\n1\n订阅密码' | sb```

一键快捷命令现实Argo临时隧道：```printf '3\n3\n1\n1' | sb```

一键快捷命令现实Argo固定隧道：```printf '3\n3\n2\n1\n固定密钥\n固定域名' | sb```

一键快捷命令现实域名分流：```printf '5\n2\n1\n后缀域名1 后缀域名2' | sb```


### Sing-box-yg脚本界面预览图（注：相关参数随意填写，仅供围观）

![1d5425c093618313888fe41a55f493f](https://github.com/user-attachments/assets/2b4b04a6-2de4-499a-afa1-ed78bccc50a8)

### 交流平台：[甬哥博客地址](https://ygkkk.blogspot.com)、[甬哥YouTube频道](https://www.youtube.com/@ygkkk)、[甬哥TG电报群组](https://t.me/+jZHc6-A-1QQ5ZGVl)、[甬哥TG电报频道](https://t.me/+DkC9ZZUgEFQzMTZl)

-----------------------------------------------------

### Serv00 / Hostuno 一键脚本

此脚本沿用原项目的三协议功能。本分支的 NaiveProxy 和内核自动更新仅适用于 VPS 版 `sb.sh`。

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Holy-Fak/sing-box-yg/main/serv00.sh)
```

-----------------------------------------------------
### 感谢支持！微信打赏甬哥侃侃侃ygkkk
![41440820a366deeb8109db5610313a1](https://github.com/user-attachments/assets/5cd2d891-ae54-4397-8211-ac4c6d1099c9)

---------------------------------------
#### 声明：所有代码来源于Github社区与ChatGPT的整合
