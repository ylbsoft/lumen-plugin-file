#!/bin/bash
# file 插件构建脚本

set -e

echo "开始构建 file 插件..."

# 检查 Rust 环境
if ! command -v cargo &> /dev/null; then
    echo "错误: 未找到 cargo 命令，请先安装 Rust"
    exit 1
fi

# 清理之前的构建
echo "清理之前的构建..."
cargo clean

# 构建插件
echo "构建插件..."
cargo build --release

# 检查构建结果
if [ -f "target/release/libfile.so" ]; then
    echo "构建成功: target/release/libfile.so"
else
    echo "错误: 构建失败，未找到输出文件"
    exit 1
fi

# 复制到插件目录
PLUGIN_DIR="${HOME}/.lumen/plugins"
mkdir -p "$PLUGIN_DIR"
cp "target/release/libfile.so" "$PLUGIN_DIR/"

echo "插件已安装到: $PLUGIN_DIR/libfile.so"
echo "构建完成！"
