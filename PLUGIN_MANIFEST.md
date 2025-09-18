# file 插件清单

## 基本信息
- 名称: file
- 版本: 1.0.0
- 作者: Lumen Developer
- 组织: lumen
- 描述: A Lumen plugin

## 权限配置
请根据实际需求修改以下权限配置：

### 文件系统权限
- 允许访问的路径: []
- 禁止访问的路径: ["/etc", "/sys", "/proc"]
- 允许的操作: ["read"]

### 网络权限
- 允许的域名: []
- 禁止的域名: ["localhost", "127.0.0.1"]
- 允许的协议: ["https"]

### 系统命令权限
- 允许的命令: []
- 禁止的命令: ["rm", "rmdir", "del"]

## 开发说明
1. 修改 src/lib.rs 实现插件功能
2. 更新 config/plugin.json 配置权限
3. 运行 cargo build 编译插件
4. 运行 cargo test 执行测试
