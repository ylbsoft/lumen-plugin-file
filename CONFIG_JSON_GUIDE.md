# JSON 配置文件指南

本项目已将所有配置文件统一为 JSON 格式，提供更好的可读性和一致性。

## 📁 配置文件列表

### 1. 插件配置

- **`config/plugin.json`** - 插件基本信息、命令、事件、权限配置
- **`build-config.json`** - 构建配置，包含目标平台、依赖、脚本等

### 2. 系统配置

- **`src-tauri/config/plugin_config.json`** - 插件系统配置
- **`src-tauri/config/permissions.json`** - 权限管理配置

### 3. 构建配置

- **`.cargo/config.json`** - Cargo 交叉编译配置
- **`.github/workflows/cross-compile.json`** - GitHub Actions 工作流配置

## 🔧 配置文件说明

### plugin.json

```json
{
  "info": {
    "name": "file",
    "version": "1.0.0",
    "author": "Mustang",
    "description": "File operations plugin",
    "organization": "ylbsoft",
    "commands": ["dir_info", "get_file_info", "process_file"],
    "events": ["file.created", "file.modified", "file.deleted"]
  },
  "permissions": {
    "filesystem": {
      "allowed_paths": ["/tmp"],
      "denied_paths": ["/etc", "/sys"],
      "allowed_operations": ["read"]
    }
  }
}
```

### build-config.json

```json
{
  "name": "file-plugin",
  "version": "1.0.0",
  "targets": [
    {
      "name": "windows-x64",
      "target": "x86_64-pc-windows-gnu",
      "artifact": "libfile.dll",
      "os": "windows",
      "arch": "x64"
    }
  ],
  "build": {
    "profile": "release",
    "optimization": {
      "level": 3,
      "lto": true,
      "strip": true
    }
  }
}
```

## 🚀 使用方法

### 1. 使用 JSON 配置构建

```bash
# 使用 JSON 配置构建
./scripts/build-json.sh

# 使用传统方式构建
./scripts/build-local.sh
```

### 2. 修改配置

所有配置都可以通过编辑对应的 JSON 文件来修改：

- **修改插件信息**: 编辑 `config/plugin.json`
- **修改构建目标**: 编辑 `build-config.json`
- **修改权限**: 编辑 `src-tauri/config/permissions.json`

### 3. 验证配置

```bash
# 验证 JSON 格式
jq . config/plugin.json
jq . build-config.json

# 构建时自动验证
cargo build --release
```

## 📋 配置项说明

### 插件配置 (plugin.json)

- `info`: 插件基本信息
- `permissions`: 权限配置
- `runtime`: 运行时配置
- `dependencies`: 依赖配置

### 构建配置 (build-config.json)

- `targets`: 目标平台列表
- `build`: 构建选项
- `dependencies`: 依赖版本
- `scripts`: 脚本命令
- `distribution`: 分发配置

### 权限配置 (permissions.json)

- `whitelist`: 白名单组织
- `blacklist`: 黑名单组织

## 🔄 迁移指南

### 从 YAML 迁移

1. 使用 `jq` 工具转换 YAML 到 JSON
2. 更新代码中的解析逻辑
3. 测试配置加载

### 从 TOML 迁移

1. 手动转换 TOML 到 JSON
2. 更新 Cargo 配置
3. 更新构建脚本

## 🛠️ 工具支持

### JSON 处理工具

- **jq**: 命令行 JSON 处理器
- **JSON Schema**: 配置验证
- **VS Code**: JSON 语法高亮和验证

### 验证脚本

```bash
# 验证所有 JSON 配置文件
find . -name "*.json" -exec jq . {} \;
```

## 📚 最佳实践

1. **统一格式**: 所有配置文件使用 JSON
2. **版本控制**: 配置文件纳入版本控制
3. **验证**: 构建前验证 JSON 格式
4. **文档**: 为每个配置项添加注释
5. **默认值**: 提供合理的默认配置

## 🐛 故障排除

### 常见问题

1. **JSON 格式错误**: 使用 `jq` 验证格式
2. **配置加载失败**: 检查文件路径和权限
3. **构建失败**: 检查目标平台配置

### 调试命令

```bash
# 检查 JSON 格式
jq . config/plugin.json

# 查看构建配置
cat build-config.json | jq '.targets'

# 验证权限配置
jq '.whitelist' src-tauri/config/permissions.json
```

---

**注意**: 所有配置文件现在都使用 JSON 格式，提供更好的可读性和工具支持。
