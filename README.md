# node-static-arm64

为 **Android / Termux（aarch64）** 准备的**全静态** Node.js 构建。

编译在 GitHub 官方的 arm64 runner（`ubuntu-24.04-arm`）上、Alpine 容器内原生完成，
工具链与目标同为 aarch64，不走交叉编译，因此没有 ABI / 运行库匹配问题。
链接使用 musl + `--fully-static`，产物是一个 **没有任何动态依赖** 的可执行文件，
直接拷到手机任何目录都能跑。

## 产物

| 文件 | 说明 |
| --- | --- |
| `node-<ver>-linux-arm64-static` | 单独的静态 node 可执行文件（约 100 MB，已 strip） |
| `node-<ver>-linux-arm64-static-full.tar.xz` | 完整安装树（`bin/node`、`npm`、`corepack`、include 头文件） |
| `SHA256SUMS.txt` | 校验值 |

## 在 Termux 上使用

```sh
# 下载 release 里的 full 包
tar -xf node-v24.23.0-linux-arm64-static-full.tar.xz
mkdir -p $PREFIX/opt/node-static
cp -r usr/local/* $PREFIX/opt/node-static/
export PATH=$PREFIX/opt/node-static/bin:$PATH
node -v
npm -v
```

因为是完全静态链接，不需要 Termux 的 `nodejs` / `libicu` 包，
也不需要 `LD_LIBRARY_PATH`；不会与 Termux 自带的 node 冲突（放在独立目录即可）。

## 验证静态链接

```sh
file node                      # ELF 64-bit LSB executable, ARM aarch64, statically linked
readelf -d node | grep NEEDED  # 应该没有任何输出
```

## 构建参数

| 参数 | 值 | 说明 |
| --- | --- | --- |
| Node 版本 | `v24.23.0`（可通过 workflow 输入改） | 24.x LTS "Krypton" |
| `--dest-cpu` | `arm64` | |
| `--fully-static` | 开启 | configure 会往链接行加 `-static` |
| `--with-intl` | `full-icu` | ICU 数据内嵌，中文日期/数字/排序正常，不需要外部 `icudt*.dat` |
| libc | musl (Alpine) | 静态 musl 优于静态 glibc：`getaddrinfo` 不需要 NSS 动态模块 |
| strip | 开启 | 去掉调试符号，减小体积 |

## 重新编译

网页上：Actions → *Build static Node.js for ARM64* → Run workflow，填版本号即可。

或者打 tag 自动构建并发布 Release：

```sh
git tag build-v24.23.0
git push origin build-v24.23.0
```

## 已知限制

- 只有 `node` / `npm` / `corepack` 等纯 JS 部分；**原生扩展（.node）不能用**，
  静态 musl 二进制无法 `dlopen` 动态库，这是全静态链接的固有代价。
- 需要内核支持 `getrandom` 或 `/dev/urandom`；Android 5.4 内核（如 ROG Phone 5）正常。
- 静态二进制不能通过 `LD_PRELOAD` 注入，也不参与系统动态库更新。

> AI生成
