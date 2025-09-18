//! # File 插件
//!
//! 这是一个完整的文件操作插件，展示了如何：
//! 1. 自动读取 plugin.json 配置文件
//! 2. 实现核心文件操作功能（dir_info）
//! 3. 处理命令和事件
//! 4. 提供完整的错误处理
//!
//! 此插件将作为对外展示的插件范例，既是基础插件，也是对外插件开发的教程。

use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::SystemTime;

/// # 插件信息
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PluginInfo {
    pub name: String,
    pub version: String,
    pub author: String,
    pub description: String,
    pub organization: String,
    pub dependencies: Vec<String>,
    pub events: Vec<String>,
    pub commands: Vec<String>,
    pub requested_permissions: Vec<serde_json::Value>,
}

/// # 插件错误
#[derive(thiserror::Error, Debug)]
pub enum PluginError {
    #[error("配置错误: {0}")]
    ConfigurationError(String),
    #[error("权限被拒绝: {0}")]
    PermissionDenied(String),
    #[error("运行时错误: {0}")]
    RuntimeError(String),
    #[error("依赖缺失: {0}")]
    DependencyMissing(String),
    #[error("插件加载失败: {0}")]
    PluginLoadError(String),
    #[error("未知错误: {0}")]
    Unknown(String),
}

/// # 事件数据
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EventData {
    pub id: String,
    pub name: String,
    pub data: serde_json::Value,
    pub source: String,
    pub timestamp: u64,
}

/// # 命令数据
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommandData {
    pub id: String,
    pub name: String,
    pub params: HashMap<String, serde_json::Value>,
    pub source: String,
}

/// # 命令结果
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommandResult {
    pub success: bool,
    pub data: Option<serde_json::Value>,
    pub error: Option<String>,
    pub duration: u64,
}

/// # 插件状态
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum PluginStatus {
    Loaded,
    Initialized,
    Running,
    Stopped,
    Failed,
}

/// # 文件节点核心结构
/// 
/// 这是从 Lumen 核心迁移过来的文件节点结构，用于表示文件系统中的文件和目录。
/// 支持懒加载、跨平台路径处理、时间戳转换等特性。
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct FileNodeCore {
    /// 文件或目录名称
    pub name: String,
    /// 完整路径（绝对路径）
    pub path: String,
    /// 是否为目录
    #[serde(rename = "isDirectory")]
    pub is_directory: bool,
    /// 子节点是否已加载（用于懒加载优化）
    pub children_loaded: bool,
    /// 子节点列表（仅目录有效）
    #[serde(skip_serializing_if = "Option::is_none")]
    pub children: Option<Vec<FileNodeCore>>,

    // === 文件属性（可选字段，减少内存占用） ===
    /// 文件大小（字节），仅文件有效
    #[serde(skip_serializing_if = "Option::is_none")]
    pub size: Option<u64>,
    /// 最后修改时间（Unix 时间戳，毫秒）
    #[serde(rename = "modifiedAt", skip_serializing_if = "Option::is_none")]
    pub modified_at: Option<u64>,
    /// 创建时间（Unix 时间戳，毫秒）
    #[serde(rename = "createdAt", skip_serializing_if = "Option::is_none")]
    pub created_at: Option<u64>,
    /// 文件扩展名（小写）
    #[serde(skip_serializing_if = "Option::is_none")]
    pub extension: Option<String>,
    /// 是否为隐藏文件
    #[serde(rename = "isHidden", skip_serializing_if = "Option::is_none")]
    pub is_hidden: Option<bool>,
    /// 是否为只读文件
    #[serde(rename = "isReadonly", skip_serializing_if = "Option::is_none")]
    pub is_readonly: Option<bool>,
}

impl FileNodeCore {
    /// # 从文件系统路径创建 FileNodeCore
    ///
    /// 这是 `FileNodeCore` 的核心构造方法，负责从文件系统路径创建文件节点。
    ///
    /// ## 参数
    /// - `path`: 文件或目录的路径
    /// - `include_children`: 是否包含子节点（用于懒加载控制）
    ///
    /// ## 设计考虑
    ///
    /// ### 1. 错误处理
    /// - 使用 `Result` 类型处理可能的 I/O 错误
    /// - 对于权限不足的情况，返回空数组而不是失败
    ///
    /// ### 2. 性能优化
    /// - 只在需要时加载子节点，支持大型目录树
    /// - 使用 `canonicalize()` 获取绝对路径，但失败时有降级处理
    ///
    /// ### 3. 跨平台兼容
    /// - 路径统一转换为正斜杠格式
    /// - 时间戳转换为毫秒级 Unix 时间戳
    ///
    /// ## 返回
    /// - `Ok(FileNodeCore)`: 成功创建的文件节点
    /// - `Err(Box<dyn std::error::Error>)`: 创建失败的错误信息
    pub fn from_path(
        path: &Path,
        include_children: bool,
    ) -> Result<Self, Box<dyn std::error::Error>> {
        let metadata = fs::metadata(path)?;
        let is_directory = metadata.is_dir();

        // 获取文件名
        let name = path
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or("Unknown")
            .to_string();

        // 获取绝对路径
        let path_str = path
            .canonicalize()
            .unwrap_or_else(|_| path.to_path_buf())
            .to_string_lossy()
            .replace('\\', "/") // 统一使用正斜杠
            .to_string();

        // 获取文件扩展名
        let extension = if !is_directory {
            path.extension()
                .and_then(|ext| ext.to_str())
                .map(|s| s.to_lowercase())
        } else {
            None
        };

        // 获取时间戳（转换为毫秒）
        let modified_at = metadata
            .modified()
            .ok()
            .and_then(|time| time.duration_since(SystemTime::UNIX_EPOCH).ok())
            .map(|duration| duration.as_millis() as u64);

        let created_at = metadata
            .created()
            .ok()
            .and_then(|time| time.duration_since(SystemTime::UNIX_EPOCH).ok())
            .map(|duration| duration.as_millis() as u64);

        // 获取文件大小（仅文件）
        let size = if !is_directory {
            Some(metadata.len())
        } else {
            None
        };

        // 检查是否为隐藏文件
        let is_hidden = name.starts_with('.');

        // 检查是否只读
        let is_readonly = metadata.permissions().readonly();

        let mut children_loaded = false; // 初始状态为未加载
                                         // 获取子节点（仅目录且需要时）
        let children = if is_directory && include_children {
            children_loaded = true;
            match Self::get_children(path) {
                Ok(children) => Some(children),
                Err(_) => Some(vec![]), // 访问被拒绝时返回空数组
            }
        } else {
            None
        };

        Ok(FileNodeCore {
            name,
            path: path_str,
            is_directory,
            children,
            size,
            modified_at,
            created_at,
            extension,
            is_hidden: Some(is_hidden),
            is_readonly: Some(is_readonly),
            children_loaded,
        })
    }

    /// # 获取目录的子节点
    ///
    /// 递归获取目录下的所有子节点，用于构建文件树结构。
    ///
    /// ## 设计考虑
    ///
    /// ### 1. 性能优化
    /// - 目录优先排序，便于用户浏览
    /// - 按名称不区分大小写排序，提供一致的浏览体验
    /// - 跳过系统文件（如 .DS_Store, Thumbs.db），减少噪音
    ///
    /// ### 2. 错误处理
    /// - 对于无法访问的文件/目录，跳过而不是失败
    /// - 确保部分失败不影响整体目录树的构建
    ///
    /// ### 3. 用户体验
    /// - 目录始终显示在文件之前
    /// - 文件名按字母顺序排列，便于查找
    ///
    /// ## 参数
    /// - `dir_path`: 要扫描的目录路径
    ///
    /// ## 返回
    /// - `Ok(Vec<FileNodeCore>)`: 子节点列表
    /// - `Err(Box<dyn std::error::Error>)`: 读取目录失败的错误
    fn get_children(dir_path: &Path) -> Result<Vec<FileNodeCore>, Box<dyn std::error::Error>> {
        let mut children = Vec::new();

        for entry in fs::read_dir(dir_path)? {
            let entry = entry?;
            let path = entry.path();

            // 跳过系统文件和隐藏文件（可选）
            if let Some(name) = path.file_name().and_then(|n| n.to_str()) {
                // 可以在这里添加过滤逻辑
                if name.starts_with(".DS_Store") || name.starts_with("Thumbs.db") {
                    continue;
                }
            }

            match Self::from_path(&path, false) {
                Ok(node) => children.push(node),
                Err(_) => {
                    // 跳过无法访问的文件/目录
                    continue;
                }
            }
        }

        // 排序：目录优先，然后按名称排序
        children.sort_by(|a, b| match (a.is_directory, b.is_directory) {
            (true, false) => std::cmp::Ordering::Less,
            (false, true) => std::cmp::Ordering::Greater,
            _ => a.name.to_lowercase().cmp(&b.name.to_lowercase()),
        });

        Ok(children)
    }
}

/// # 插件配置结构
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PluginConfig {
    pub info: PluginInfo,
    pub permissions: serde_json::Value,
    pub runtime: serde_json::Value,
    pub dependencies: serde_json::Value,
    pub metadata: serde_json::Value,
}

/// # 插件接口
#[async_trait::async_trait]
pub trait Plugin: Send + Sync + 'static {
    fn info(&self) -> PluginInfo;
    async fn initialize(&self) -> Result<(), PluginError>;
    async fn start(&self) -> Result<(), PluginError>;
    async fn stop(&self) -> Result<(), PluginError>;
    async fn handle_event(&self, event: EventData) -> Result<Option<EventData>, PluginError>;
    async fn handle_command(&self, command: CommandData) -> Result<CommandResult, PluginError>;
    fn status(&self) -> PluginStatus;
}

/// # File 插件实现
///
/// 这是一个完整的文件操作插件，展示了如何：
/// 1. 自动读取 plugin.json 配置文件
/// 2. 实现核心文件操作功能（dir_info）
/// 3. 处理命令和事件
/// 4. 提供完整的错误处理
pub struct FilePlugin {
    info: PluginInfo,
    config: PluginConfig,
}

impl FilePlugin {
    /// 创建新的插件实例，自动读取配置文件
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

        let config_content = config_content
            .ok_or("未找到 plugin.json 配置文件")?;

        let config: PluginConfig = serde_json::from_str(&config_content)?;

        Ok(Self {
            info: config.info.clone(),
            config,
        })
    }

    /// 获取插件配置
    pub fn get_config(&self) -> &PluginConfig {
        &self.config
    }

    /// 处理 dir_info 命令
    async fn handle_dir_info(&self, params: &HashMap<String, serde_json::Value>) -> Result<CommandResult, PluginError> {
        let path_str = params
            .get("path")
            .and_then(|v| v.as_str())
            .ok_or_else(|| PluginError::ConfigurationError("缺少 path 参数".to_string()))?;

        let path = PathBuf::from(path_str);
        
        match FileNodeCore::from_path(&path, true) {
            Ok(node) => {
                Ok(CommandResult {
                    success: true,
                    data: Some(serde_json::to_value(node).map_err(|e| PluginError::RuntimeError(e.to_string()))?),
                    error: None,
                    duration: 0,
                })
            }
            Err(e) => {
                Ok(CommandResult {
                    success: false,
                    data: None,
                    error: Some(format!("读取目录失败: {}", e)),
                    duration: 0,
                })
            }
        }
    }

    /// 处理 get_file_info 命令
    async fn handle_get_file_info(&self, params: &HashMap<String, serde_json::Value>) -> Result<CommandResult, PluginError> {
        let path_str = params
            .get("path")
            .and_then(|v| v.as_str())
            .ok_or_else(|| PluginError::ConfigurationError("缺少 path 参数".to_string()))?;

        let path = PathBuf::from(path_str);
        
        match FileNodeCore::from_path(&path, false) {
            Ok(node) => {
                Ok(CommandResult {
                    success: true,
                    data: Some(serde_json::to_value(node).map_err(|e| PluginError::RuntimeError(e.to_string()))?),
                    error: None,
                    duration: 0,
                })
            }
            Err(e) => {
                Ok(CommandResult {
                    success: false,
                    data: None,
                    error: Some(format!("读取文件信息失败: {}", e)),
                    duration: 0,
                })
            }
        }
    }

    /// 处理 process_file 命令
    async fn handle_process_file(&self, params: &HashMap<String, serde_json::Value>) -> Result<CommandResult, PluginError> {
        let path_str = params
            .get("file_path")
            .and_then(|v| v.as_str())
            .ok_or_else(|| PluginError::ConfigurationError("缺少 file_path 参数".to_string()))?;

        // 模拟文件处理
        let path = PathBuf::from(path_str);
        if !path.exists() {
            return Ok(CommandResult {
                success: false,
                data: None,
                error: Some("文件不存在".to_string()),
                duration: 0,
            });
        }

        // 这里可以添加实际的文件处理逻辑
        Ok(CommandResult {
            success: true,
            data: Some(serde_json::json!({
                "message": "文件处理完成",
                "file_path": path_str,
                "processed_at": SystemTime::now()
                    .duration_since(SystemTime::UNIX_EPOCH)
                    .unwrap()
                    .as_millis() as u64
            })),
            error: None,
            duration: 100,
        })
    }
}

#[async_trait::async_trait]
impl Plugin for FilePlugin {
    fn info(&self) -> PluginInfo {
        self.info.clone()
    }

    async fn initialize(&self) -> Result<(), PluginError> {
        println!("{} 插件初始化完成", self.info.name);
        println!("插件版本: {}", self.info.version);
        println!("插件作者: {}", self.info.author);
        println!("插件描述: {}", self.info.description);
        println!("插件组织: {}", self.info.organization);
        println!("支持的命令: {:?}", self.info.commands);
        println!("支持的事件: {:?}", self.info.events);
        Ok(())
    }

    async fn start(&self) -> Result<(), PluginError> {
        println!("{} 插件启动完成", self.info.name);
        Ok(())
    }

    async fn stop(&self) -> Result<(), PluginError> {
        println!("{} 插件停止完成", self.info.name);
        Ok(())
    }

    async fn handle_event(&self, event: EventData) -> Result<Option<EventData>, PluginError> {
        println!("处理事件: {} - {:?}", event.name, event.data);
        
        // 处理文件相关事件
        match event.name.as_str() {
            "file.created" => {
                println!("文件创建事件: {:?}", event.data);
            }
            "file.modified" => {
                println!("文件修改事件: {:?}", event.data);
            }
            "file.deleted" => {
                println!("文件删除事件: {:?}", event.data);
            }
            _ => {
                println!("未知事件: {}", event.name);
            }
        }
        
        Ok(None)
    }

    async fn handle_command(&self, command: CommandData) -> Result<CommandResult, PluginError> {
        println!("处理命令: {} - {:?}", command.name, command.params);
        
        match command.name.as_str() {
            "dir_info" => {
                self.handle_dir_info(&command.params).await
            }
            "get_file_info" => {
                self.handle_get_file_info(&command.params).await
            }
            "process_file" => {
                self.handle_process_file(&command.params).await
            }
            _ => {
                Ok(CommandResult {
                    success: false,
                    data: None,
                    error: Some(format!("未知命令: {}", command.name)),
                    duration: 0,
                })
            }
        }
    }

    fn status(&self) -> PluginStatus {
        PluginStatus::Running
    }
}

// 导出插件实例
#[no_mangle]
pub extern "C" fn create_plugin() -> *mut dyn Plugin {
    match FilePlugin::new() {
        Ok(plugin) => Box::into_raw(Box::new(plugin)),
        Err(e) => {
            eprintln!("创建插件失败: {}", e);
            // 返回一个默认的插件实例
            Box::into_raw(Box::new(FilePlugin {
                info: PluginInfo {
                    name: "file".to_string(),
                    version: "1.0.0".to_string(),
                    author: "Unknown".to_string(),
                    description: "Plugin with configuration error".to_string(),
                    organization: "unknown".to_string(),
                    dependencies: vec![],
                    events: vec![],
                    commands: vec![],
                    requested_permissions: vec![],
                },
                config: PluginConfig {
                    info: PluginInfo {
                        name: "file".to_string(),
                        version: "1.0.0".to_string(),
                        author: "Unknown".to_string(),
                        description: "Plugin with configuration error".to_string(),
                        organization: "unknown".to_string(),
                        dependencies: vec![],
                        events: vec![],
                        commands: vec![],
                        requested_permissions: vec![],
                    },
                    permissions: serde_json::Value::Object(serde_json::Map::new()),
                    runtime: serde_json::Value::Object(serde_json::Map::new()),
                    dependencies: serde_json::Value::Object(serde_json::Map::new()),
                    metadata: serde_json::Value::Object(serde_json::Map::new()),
                },
            }))
        }
    }
}