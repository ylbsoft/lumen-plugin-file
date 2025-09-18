# File Plugin - Lumen 插件开发教程

这是一个完整的 Lumen 文件操作插件，展示了如何开发、配置和使用 Lumen 插件系统。此插件将作为对外展示的插件范例，既是基础插件，也是对外插件开发的教程。

## 📋 功能特性

### 核心功能

- **目录信息获取** (`dir_info`): 从 Lumen 核心迁移的完整目录扫描功能
- **文件信息获取** (`get_file_info`): 获取单个文件或目录的基本信息
- **文件处理** (`process_file`): 模拟文件处理功能
- **事件监听**: 支持文件创建、修改、删除事件

### 技术特性

- **自动配置读取**: 自动从 `plugin.json` 读取配置信息
- **跨平台兼容**: 支持 Windows、macOS、Linux
- **懒加载支持**: 支持大型目录树的懒加载
- **错误处理**: 完整的错误处理和恢复机制
- **类型安全**: 完整的 TypeScript 类型定义

## 🚀 快速开始

### 1. 插件结构

```
backend-plugins/file/
├── src/
│   └── lib.rs              # 插件主代码
├── config/
│   └── plugin.json         # 插件配置文件
├── examples/
│   └── frontend_usage.ts   # 前端使用示例
├── Cargo.toml              # Rust 依赖配置
└── README.md               # 本文档
```

### 2. 配置文件

插件使用 `config/plugin.json` 进行配置：

```json
{
  "info": {
    "name": "file",
    "version": "1.0.0",
    "author": "Mustang",
    "description": "This is a Lumen backend plugin that provides basic file services",
    "organization": "ylbsoft",
    "commands": ["dir_info", "get_file_info", "process_file"],
    "events": ["file.created", "file.modified", "file.deleted"]
  },
  "permissions": {
    "filesystem": {
      "allowed_paths": ["/tmp"],
      "denied_paths": ["/etc", "/sys", "/proc"],
      "allowed_operations": ["read"]
    }
  }
}
```

### 3. 后端使用

```rust
use file_plugin::{FilePlugin, FileNodeCore};

// 创建插件实例（自动读取配置）
let plugin = FilePlugin::new()?;

// 获取目录信息
let dir_info = FileNodeCore::from_path(Path::new("/tmp"), true)?;
println!("目录信息: {:?}", dir_info);
```

### 4. 前端使用

```typescript
import { FilePluginClient } from "./examples/frontend_usage";

const client = new FilePluginClient();

// 获取目录信息
const result = await client.getDirInfo("/tmp");
if (result.success) {
  console.log("目录内容:", result.data);
}

// 监听文件事件
await client.listenToFileEvents(
  (data) => console.log("文件创建:", data),
  (data) => console.log("文件修改:", data),
  (data) => console.log("文件删除:", data)
);
```

## 🔧 开发指南

### 1. 插件接口实现

所有 Lumen 插件都必须实现 `Plugin` trait：

```rust
#[async_trait::async_trait]
impl Plugin for FilePlugin {
    fn info(&self) -> PluginInfo { /* ... */ }
    async fn initialize(&self) -> Result<(), PluginError> { /* ... */ }
    async fn start(&self) -> Result<(), PluginError> { /* ... */ }
    async fn stop(&self) -> Result<(), PluginError> { /* ... */ }
    async fn handle_event(&self, event: EventData) -> Result<Option<EventData>, PluginError> { /* ... */ }
    async fn handle_command(&self, command: CommandData) -> Result<CommandResult, PluginError> { /* ... */ }
    fn status(&self) -> PluginStatus { /* ... */ }
}
```

### 2. 命令处理

插件通过 `handle_command` 方法处理来自前端的命令：

```rust
async fn handle_command(&self, command: CommandData) -> Result<CommandResult, PluginError> {
    match command.name.as_str() {
        "dir_info" => self.handle_dir_info(&command.params).await,
        "get_file_info" => self.handle_get_file_info(&command.params).await,
        "process_file" => self.handle_process_file(&command.params).await,
        _ => Err(PluginError::Unknown(format!("未知命令: {}", command.name))),
    }
}
```

### 3. 事件处理

插件可以监听和处理系统事件：

```rust
async fn handle_event(&self, event: EventData) -> Result<Option<EventData>, PluginError> {
    match event.name.as_str() {
        "file.created" => {
            println!("文件创建事件: {:?}", event.data);
            Ok(None)
        }
        "file.modified" => {
            println!("文件修改事件: {:?}", event.data);
            Ok(None)
        }
        _ => Ok(None),
    }
}
```

### 4. 配置管理

插件自动从 `plugin.json` 读取配置：

```rust
impl FilePlugin {
    pub fn new() -> Result<Self, Box<dyn std::error::Error>> {
        // 尝试从多个位置读取配置文件
        let config_paths = [
            "config/plugin.json",
            "../config/plugin.json",
            "../../config/plugin.json",
            "./plugin.json",
        ];

        let mut config_content = None;
        for path in &config_paths {
            if Path::new(path).exists() {
                config_content = Some(fs::read_to_string(path)?);
                break;
            }
        }

        let config: PluginConfig = serde_json::from_str(&config_content?)?;
        Ok(Self { info: config.info.clone(), config })
    }
}
```

## 📚 核心数据结构

### FileNodeCore

这是从 Lumen 核心迁移过来的文件节点结构：

```rust
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct FileNodeCore {
    pub name: String,                    // 文件或目录名称
    pub path: String,                    // 完整路径（绝对路径）
    pub is_directory: bool,              // 是否为目录
    pub children_loaded: bool,           // 子节点是否已加载
    pub children: Option<Vec<FileNodeCore>>, // 子节点列表
    pub size: Option<u64>,               // 文件大小（字节）
    pub modified_at: Option<u64>,        // 最后修改时间
    pub created_at: Option<u64>,         // 创建时间
    pub extension: Option<String>,       // 文件扩展名
    pub is_hidden: Option<bool>,         // 是否为隐藏文件
    pub is_readonly: Option<bool>,       // 是否为只读文件
}
```

### 命令参数

```typescript
// 目录信息命令
interface DirInfoParams {
  path: string;
}

// 文件信息命令
interface GetFileInfoParams {
  path: string;
}

// 文件处理命令
interface ProcessFileParams {
  file_path: string;
}
```

## 🛠️ 构建和部署

### 1. 构建插件

```bash
cd backend-plugins/file
cargo build --release
```

### 2. 安装插件

```bash
# 使用 lumen-plugin CLI 工具
lumen-plugin install target/release/libfile.so

# 或手动复制到插件目录
cp target/release/libfile.so ~/.lumen/plugins/
```

### 3. 验证插件

```bash
# 列出已安装的插件
lumen-plugin list

# 验证插件配置
lumen-plugin validate ~/.lumen/plugins/libfile.so
```

## 🔒 安全考虑

### 1. 权限控制

插件通过 `plugin.json` 中的 `permissions` 字段控制文件系统访问：

```json
{
  "permissions": {
    "filesystem": {
      "allowed_paths": ["/tmp"],
      "denied_paths": ["/etc", "/sys", "/proc"],
      "allowed_operations": ["read"]
    }
  }
}
```

### 2. 组织验证

插件必须包含有效的组织前缀：

```json
{
  "info": {
    "organization": "ylbsoft" // 必须包含组织前缀
  }
}
```

### 3. 依赖管理

插件可以声明对其他插件的依赖：

```json
{
  "dependencies": {
    "required_plugins": ["base-plugin"],
    "optional_plugins": ["optional-plugin"]
  }
}
```

## 📖 最佳实践

### 1. 错误处理

- 使用 `Result<T, PluginError>` 处理所有可能的错误
- 提供有意义的错误消息
- 区分不同类型的错误（配置错误、权限错误、运行时错误等）

### 2. 性能优化

- 使用懒加载处理大型目录树
- 避免在 `initialize` 方法中执行耗时操作
- 合理使用缓存机制

### 3. 配置管理

- 所有配置都应该通过 `plugin.json` 进行
- 提供合理的默认值
- 支持配置验证

### 4. 文档和示例

- 提供完整的前端使用示例
- 包含详细的 API 文档
- 提供常见使用场景的示例

## 🤝 贡献指南

1. Fork 本仓库
2. 创建功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add some amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 打开 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 🙏 致谢

- Lumen 核心团队
- Rust 社区
- Tauri 框架
- 所有贡献者

---

**注意**: 这是一个示例插件，用于演示 Lumen 插件系统的使用方法。在生产环境中使用前，请确保进行充分的测试和安全审查。
