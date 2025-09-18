//! # file 插件消息总线
//!
//! 提供插件间通信的消息总线功能，支持事件订阅和发布。

use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::sync::Arc;
use tokio::sync::RwLock;

/// # 消息类型
#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum MessageType {
    /// 事件消息
    Event {
        name: String,
        data: serde_json::Value,
        source: String,
        timestamp: u64,
    },
    /// 命令消息
    Command {
        name: String,
        params: HashMap<String, serde_json::Value>,
        source: String,
        id: String,
    },
    /// 响应消息
    Response {
        success: bool,
        data: Option<serde_json::Value>,
        message: Option<String>,
        request_id: String,
    },
}

/// # 消息总线
///
/// 负责管理插件间的消息通信
pub struct MessageBus {
    /// 消息监听器
    listeners: Arc<RwLock<HashMap<String, Vec<MessageListener>>>>,
    /// 消息历史
    message_history: Arc<RwLock<Vec<MessageType>>>,
    /// 最大历史记录数量
    max_history: usize,
}

/// # 消息监听器
pub struct MessageListener {
    /// 监听器ID
    pub id: String,
    /// 插件ID
    pub plugin_id: String,
    /// 消息类型过滤器
    pub message_filter: Option<String>,
    /// 处理函数
    pub handler: Box<dyn MessageHandler + Send + Sync>,
    /// 优先级
    pub priority: i32,
    /// 是否启用
    pub enabled: bool,
}

/// # 消息处理器 trait
#[async_trait::async_trait]
pub trait MessageHandler: Send + Sync {
    /// 处理消息
    async fn handle(&self, message: &MessageType) -> Result<Option<MessageType>, String>;
}

impl MessageBus {
    /// 创建新的消息总线
    pub fn new() -> Self {
        Self {
            listeners: Arc::new(RwLock::new(HashMap::new())),
            message_history: Arc::new(RwLock::new(Vec::new())),
            max_history: 1000,
        }
    }

    /// 发布消息
    pub async fn publish(&self, message: MessageType) -> Result<(), String> {
        // 记录消息历史
        self.record_message(&message).await;

        // 获取监听器
        let listeners = {
            let listeners_map = self.listeners.read().await;
            listeners_map
                .get(&self.get_message_key(&message))
                .map(|listeners| listeners.clone())
                .unwrap_or_else(Vec::new)
        };

        // 按优先级排序
        let mut sorted_listeners = listeners;
        sorted_listeners.sort_by_key(|listener| listener.priority);

        // 处理消息
        for listener in sorted_listeners {
            if !listener.enabled {
                continue;
            }

            match listener.handler.handle(&message).await {
                Ok(Some(new_message)) => {
                    // 监听器返回了新消息，递归发布
                    self.publish(new_message).await?;
                }
                Ok(None) => {
                    // 监听器处理完成
                }
                Err(e) => {
                    eprintln!("消息处理错误: {}", e);
                }
            }
        }

        Ok(())
    }

    /// 订阅消息
    pub async fn subscribe<F>(&self, plugin_id: &str, message_filter: Option<&str>, handler: F) -> Result<String, String>
    where
        F: MessageHandler + 'static,
    {
        let listener_id = uuid::Uuid::new_v4().to_string();
        let listener = MessageListener {
            id: listener_id.clone(),
            plugin_id: plugin_id.to_string(),
            message_filter: message_filter.map(|s| s.to_string()),
            handler: Box::new(handler),
            priority: 0,
            enabled: true,
        };

        let key = message_filter.unwrap_or("*").to_string();
        let mut listeners_map = self.listeners.write().await;
        listeners_map.entry(key).or_insert_with(Vec::new).push(listener);

        Ok(listener_id)
    }

    /// 取消订阅
    pub async fn unsubscribe(&self, plugin_id: &str, message_filter: Option<&str>) -> Result<(), String> {
        let mut listeners_map = self.listeners.write().await;
        
        if let Some(filter) = message_filter {
            if let Some(listeners) = listeners_map.get_mut(filter) {
                listeners.retain(|listener| listener.plugin_id != plugin_id);
            }
        } else {
            // 取消所有订阅
            for listeners in listeners_map.values_mut() {
                listeners.retain(|listener| listener.plugin_id != plugin_id);
            }
        }

        Ok(())
    }

    /// 获取消息键
    fn get_message_key(&self, message: &MessageType) -> String {
        match message {
            MessageType::Event { name, .. } => format!("event:{}", name),
            MessageType::Command { name, .. } => format!("command:{}", name),
            MessageType::Response { .. } => "response".to_string(),
        }
    }

    /// 记录消息历史
    async fn record_message(&self, message: &MessageType) {
        let mut history = self.message_history.write().await;
        history.push(message.clone());

        // 限制历史记录数量
        if history.len() > self.max_history {
            history.drain(0..history.len() - self.max_history);
        }
    }
}

impl Default for MessageBus {
    fn default() -> Self {
        Self::new()
    }
}
