#!/bin/bash
# file 插件测试脚本

set -e

echo "开始测试 file 插件..."

# 运行单元测试
echo "运行单元测试..."
cargo test

# 运行集成测试
echo "运行集成测试..."
cargo test --test integration_tests

# 运行示例
echo "运行示例..."
cargo run --example basic_usage

echo "所有测试通过！"
