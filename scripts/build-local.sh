#!/bin/bash

# File 插件本地交叉编译脚本
# 支持在当前平台上编译所有可能的目标

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🚀 开始 File 插件本地交叉编译...${NC}"

# 检查 Rust 工具链
if ! command -v rustup &> /dev/null; then
    echo -e "${RED}❌ rustup 未安装，请先安装 Rust${NC}"
    exit 1
fi

# 安装目标平台
echo -e "${YELLOW}📦 安装目标平台...${NC}"
rustup target add x86_64-pc-windows-gnu
rustup target add aarch64-apple-darwin
rustup target add x86_64-unknown-linux-gnu

# 创建分发目录
mkdir -p dist

# 根据当前平台编译
case "$(uname -s)" in
    Darwin*)
        echo -e "${BLUE}🍎 在 macOS 上编译...${NC}"
        
        # 编译 macOS ARM64
        echo -e "${YELLOW}编译 macOS ARM64...${NC}"
        cargo build --release --target aarch64-apple-darwin
        cp target/aarch64-apple-darwin/release/libfile.dylib dist/libfile-macos-arm64.dylib
        
        # 编译 macOS Intel (如果当前是 Intel Mac)
        if [[ $(uname -m) == "x86_64" ]]; then
            echo -e "${YELLOW}编译 macOS Intel...${NC}"
            cargo build --release --target x86_64-apple-darwin
            cp target/x86_64-apple-darwin/release/libfile.dylib dist/libfile-macos-intel.dylib
        fi
        
        echo -e "${GREEN}✅ macOS 编译完成${NC}"
        ;;
        
    Linux*)
        echo -e "${BLUE}🐧 在 Linux 上编译...${NC}"
        
        # 编译 Linux x64
        echo -e "${YELLOW}编译 Linux x64...${NC}"
        cargo build --release --target x86_64-unknown-linux-gnu
        cp target/x86_64-unknown-linux-gnu/release/libfile.so dist/libfile-linux-x64.so
        
        echo -e "${GREEN}✅ Linux 编译完成${NC}"
        ;;
        
    CYGWIN*|MINGW*|MSYS*)
        echo -e "${BLUE}🪟 在 Windows 上编译...${NC}"
        
        # 编译 Windows x64
        echo -e "${YELLOW}编译 Windows x64...${NC}"
        cargo build --release --target x86_64-pc-windows-gnu
        cp target/x86_64-pc-windows-gnu/release/libfile.dll dist/libfile-windows-x64.dll
        
        echo -e "${GREEN}✅ Windows 编译完成${NC}"
        ;;
        
    *)
        echo -e "${RED}❌ 不支持的操作系统: $(uname -s)${NC}"
        exit 1
        ;;
esac

# 复制配置文件
cp config/plugin.json dist/
cp README.md dist/
cp examples/frontend_usage.ts dist/

# 创建安装脚本
cat > dist/install.sh << 'EOF'
#!/bin/bash
# File 插件安装脚本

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

chmod +x dist/install.sh

# 创建 Windows 安装脚本
cat > dist/install.bat << 'EOF'
@echo off
REM File 插件安装脚本 (Windows)

set PLUGIN_DIR=%USERPROFILE%\.lumen\plugins
if not exist "%PLUGIN_DIR%" mkdir "%PLUGIN_DIR%"

if exist "libfile-windows-x64.dll" (
    copy "libfile-windows-x64.dll" "%PLUGIN_DIR%\libfile.dll"
    copy "plugin.json" "%PLUGIN_DIR%\"
    echo ✅ File 插件安装成功到: %PLUGIN_DIR%
    echo 📁 插件文件: libfile-windows-x64.dll
) else (
    echo ❌ 找不到 Windows 插件文件
    echo 💡 可用文件:
    dir *.dll 2>nul
    exit /b 1
)
EOF

# 显示结果
echo ""
echo -e "${GREEN}🎉 本地交叉编译完成！${NC}"
echo ""
echo -e "${BLUE}📋 编译结果:${NC}"
ls -la dist/
echo ""
echo -e "${BLUE}💡 使用方法:${NC}"
echo -e "${YELLOW}1. 进入 dist 目录${NC}"
echo -e "${YELLOW}2. 运行 ./install.sh (Linux/macOS) 或 install.bat (Windows)${NC}"
echo -e "${YELLOW}3. 或者手动复制插件文件到 ~/.lumen/plugins/ 目录${NC}"
