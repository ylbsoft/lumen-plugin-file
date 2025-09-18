# file 插件开发指南

## 开发环境设置

### 1. 安装 Rust

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source ~/.cargo/env
```

### 2. 安装依赖

```bash
cargo build
```

### 3. 运行测试

```bash
cargo test
```

## 开发流程

### 1. 修改源代码

编辑 `src/lib.rs` 文件，实现插件功能。

### 2. 更新配置

修改 `config/plugin.json` 文件，配置插件权限和参数。

### 3. 编写测试

在 `tests/` 目录中添加测试代码。

### 4. 构建插件

```bash
cargo build --release
```

### 5. 测试插件

```bash
cargo test
./scripts/test.sh
```

## 调试技巧

### 1. 启用日志

```bash
RUST_LOG=debug cargo run
```

### 2. 使用调试器

```bash
gdb target/debug/libfile.so
```

### 3. 性能分析

```bash
cargo build --release
perf record ./target/release/libfile.so
```

## 发布流程

### 1. 更新版本

修改 `Cargo.toml` 中的版本号。

### 2. 构建发布版本

```bash
cargo build --release
```

### 3. 创建发布包

```bash
./scripts/deploy.sh
```

### 4. 测试发布包

```bash
tar -xzf file-1.0.0.tar.gz
# 测试插件
```

## 常见问题

### Q: 插件加载失败

A: 检查插件文件是否存在，权限是否正确。

### Q: 权限被拒绝

A: 检查 `config/plugin.json` 中的权限配置。

### Q: 编译错误

A: 检查 Rust 版本和依赖项。

## 贡献指南

1. Fork 项目
2. 创建功能分支
3. 提交更改
4. 创建 Pull Request

## 联系方式

- 作者：Lumen Developer
- 邮箱：your-email@example.com
- 项目地址：https://github.com/your-org/file
