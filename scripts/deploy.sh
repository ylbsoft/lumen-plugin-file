#!/bin/bash
# file 插件部署脚本

set -e

echo "开始部署 file 插件..."

# 构建插件
echo "构建插件..."
cargo build --release

# 创建插件包
PLUGIN_PACKAGE="file-1.0.0.tar.gz"
echo "创建插件包: $PLUGIN_PACKAGE"

tar -czf "$PLUGIN_PACKAGE" \\
    target/release/libfile.so \\
    config/ \\
    README.md \\
    PLUGIN_MANIFEST.md

echo "插件包已创建: $PLUGIN_PACKAGE"
echo "部署完成！"
