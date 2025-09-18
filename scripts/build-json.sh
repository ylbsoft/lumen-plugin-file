#!/bin/bash

# File 插件 JSON 配置构建脚本
# 使用 JSON 配置文件进行构建

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 读取 JSON 配置
CONFIG_FILE="build-config.json"
if [ ! -f "$CONFIG_FILE" ]; then
    echo -e "${RED}❌ 找不到配置文件: $CONFIG_FILE${NC}"
    exit 1
fi

echo -e "${BLUE}🚀 使用 JSON 配置构建 File 插件...${NC}"

# 解析 JSON 配置
PLUGIN_NAME=$(cat "$CONFIG_FILE" | jq -r '.name')
VERSION=$(cat "$CONFIG_FILE" | jq -r '.version')
DESCRIPTION=$(cat "$CONFIG_FILE" | jq -r '.description')

echo -e "${BLUE}插件名称: $PLUGIN_NAME${NC}"
echo -e "${BLUE}版本: $VERSION${NC}"
echo -e "${BLUE}描述: $DESCRIPTION${NC}"
echo ""

# 获取目标平台列表
TARGETS=$(cat "$CONFIG_FILE" | jq -r '.targets[].target')
echo -e "${YELLOW}📦 目标平台:${NC}"
echo "$TARGETS"
echo ""

# 安装目标平台
echo -e "${YELLOW}📦 安装目标平台...${NC}"
for target in $TARGETS; do
    echo -e "${YELLOW}安装: $target${NC}"
    rustup target add "$target"
done

# 创建分发目录
DIST_DIR=$(cat "$CONFIG_FILE" | jq -r '.distribution.output_dir')
mkdir -p "$DIST_DIR"

# 根据当前平台编译
CURRENT_OS=$(uname -s)
CURRENT_ARCH=$(uname -m)

echo -e "${BLUE}当前平台: $CURRENT_OS $CURRENT_ARCH${NC}"

# 查找匹配的目标
MATCHING_TARGETS=$(cat "$CONFIG_FILE" | jq -r --arg os "$CURRENT_OS" --arg arch "$CURRENT_ARCH" '
    .targets[] | 
    select(
        ($os == "Darwin" and .os == "macos") or
        ($os == "Linux" and .os == "linux") or
        ($os == "CYGWIN" or $os == "MINGW" or $os == "MSYS" and .os == "windows")
    ) | 
    select(
        ($arch == "arm64" and .arch == "arm64") or
        ($arch == "x86_64" and .arch == "x64")
    ) |
    .target
')

if [ -z "$MATCHING_TARGETS" ]; then
    echo -e "${YELLOW}💡 未找到完全匹配的目标，使用默认目标${NC}"
    MATCHING_TARGETS=$(cat "$CONFIG_FILE" | jq -r '.targets[0].target')
fi

echo -e "${YELLOW}将编译目标: $MATCHING_TARGETS${NC}"

# 编译
for target in $MATCHING_TARGETS; do
    echo -e "${BLUE}🔨 编译目标: $target${NC}"
    
    # 获取目标配置
    TARGET_CONFIG=$(cat "$CONFIG_FILE" | jq -r --arg target "$target" '.targets[] | select(.target == $target)')
    ARTIFACT=$(echo "$TARGET_CONFIG" | jq -r '.artifact')
    TARGET_NAME=$(echo "$TARGET_CONFIG" | jq -r '.name')
    
    # 编译
    cargo build --release --target "$target"
    
    if [ $? -eq 0 ]; then
        # 复制到分发目录
        cp "target/$target/release/$ARTIFACT" "$DIST_DIR/libfile-$TARGET_NAME.${ARTIFACT##*.}"
        echo -e "${GREEN}✅ $target 编译成功${NC}"
    else
        echo -e "${RED}❌ $target 编译失败${NC}"
        exit 1
    fi
done

# 复制配置文件
INCLUDE_FILES=$(cat "$CONFIG_FILE" | jq -r '.distribution.include_files[]')
for file in $INCLUDE_FILES; do
    if [ -f "$file" ]; then
        cp "$file" "$DIST_DIR/"
        echo -e "${GREEN}✅ 复制: $file${NC}"
    else
        echo -e "${YELLOW}⚠️  文件不存在: $file${NC}"
    fi
done

# 创建安装脚本
cat > "$DIST_DIR/install.sh" << 'EOF'
#!/bin/bash
# File 插件安装脚本 (JSON 配置版本)

PLUGIN_DIR="$HOME/.lumen/plugins"
mkdir -p "$PLUGIN_DIR"

# 检测操作系统和架构
OS=$(uname -s)
ARCH=$(uname -m)

case "$OS" in
    Darwin*)
        if [[ "$ARCH" == "arm64" ]]; then
            PLUGIN_FILE="libfile-macos-arm64.dylib"
        else
            PLUGIN_FILE="libfile-macos-intel.dylib"
        fi
        ;;
    Linux*)
        PLUGIN_FILE="libfile-linux-x64.so"
        ;;
    CYGWIN*|MINGW*|MSYS*)
        PLUGIN_FILE="libfile-windows-x64.dll"
        ;;
    *)
        echo "不支持的操作系统: $OS"
        exit 1
        ;;
esac

if [ -f "$PLUGIN_FILE" ]; then
    cp "$PLUGIN_FILE" "$PLUGIN_DIR/libfile.$(echo $PLUGIN_FILE | cut -d. -f2)"
    cp "plugin.json" "$PLUGIN_DIR/"
    echo "✅ File 插件安装成功到: $PLUGIN_DIR"
    echo "📁 插件文件: $PLUGIN_FILE"
else
    echo "❌ 找不到适合当前平台的插件文件"
    echo "💡 可用文件:"
    ls -la *.dll *.dylib *.so 2>/dev/null || true
    exit 1
fi
EOF

chmod +x "$DIST_DIR/install.sh"

# 显示结果
echo ""
echo -e "${GREEN}🎉 JSON 配置构建完成！${NC}"
echo ""
echo -e "${BLUE}📋 构建结果:${NC}"
ls -la "$DIST_DIR/"
echo ""
echo -e "${BLUE}💡 使用方法:${NC}"
echo -e "${YELLOW}1. 进入 $DIST_DIR 目录${NC}"
echo -e "${YELLOW}2. 运行 ./install.sh${NC}"
echo -e "${YELLOW}3. 或者手动复制插件文件到 ~/.lumen/plugins/ 目录${NC}"
