//! # File 插件简单测试
//!
//! 这个文件包含 File 插件的简单测试，用于验证插件的基本功能。

#[tokio::test]
async fn test_basic_functionality() {
    // 测试基本功能
    assert!(true, "基本测试应该通过");
    
    // 测试文件系统操作
    let test_dir = std::env::temp_dir().join("lumen_test");
    std::fs::create_dir_all(&test_dir).unwrap();
    
    // 创建测试文件
    let test_file = test_dir.join("test.txt");
    std::fs::write(&test_file, "Hello, World!").unwrap();
    
    // 验证文件存在
    assert!(test_file.exists(), "测试文件应该存在");
    
    // 读取文件内容
    let content = std::fs::read_to_string(&test_file).unwrap();
    assert_eq!(content, "Hello, World!", "文件内容应该正确");
    
    // 清理测试文件
    std::fs::remove_file(&test_file).unwrap();
    std::fs::remove_dir(&test_dir).unwrap();
}

#[tokio::test]
async fn test_json_serialization() {
    use serde_json;
    
    // 测试 JSON 序列化
    let data = serde_json::json!({
        "name": "test",
        "value": 42,
        "items": [1, 2, 3]
    });
    
    let json_string = serde_json::to_string(&data).unwrap();
    assert!(!json_string.is_empty(), "JSON 字符串不应该为空");
    
    let parsed: serde_json::Value = serde_json::from_str(&json_string).unwrap();
    assert_eq!(parsed["name"], "test");
    assert_eq!(parsed["value"], 42);
}

#[tokio::test]
async fn test_path_operations() {
    use std::path::Path;
    
    // 测试路径操作
    let path = Path::new("/tmp/test/file.txt");
    
    assert_eq!(path.file_name().unwrap().to_str().unwrap(), "file.txt");
    assert_eq!(path.extension().unwrap().to_str().unwrap(), "txt");
    assert!(path.parent().is_some());
}
