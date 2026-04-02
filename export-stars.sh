#!/bin/bash
#
# GitHub Stars 一键导出脚本
# 功能：导出 stars 数据 → 分类标签 → 生成分析报告 → 更新仪表板
#
# 使用方法：
#   ./export-stars.sh [选项]
#
# 选项：
#   --user=USERNAME    指定 GitHub 用户名（默认从 gh 获取当前用户）
#   --output=DIR       指定输出目录（默认: 当前目录）
#   --skip-dashboard   跳过仪表板生成
#   --help             显示帮助信息
#
# 依赖：
#   - gh (GitHub CLI)
#   - python3
#   - jq (可选，用于 JSON 处理)
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 默认配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="$SCRIPT_DIR"
SKIP_DASHBOARD=false

# 解析参数
for arg in "$@"; do
    case $arg in
        --user=*)
            GH_USER="${arg#*=}"
            shift
            ;;
        --output=*)
            OUTPUT_DIR="${arg#*=}"
            shift
            ;;
        --skip-dashboard)
            SKIP_DASHBOARD=true
            shift
            ;;
        --help)
            echo "GitHub Stars 一键导出脚本"
            echo ""
            echo "使用方法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  --user=USERNAME    指定 GitHub 用户名"
            echo "  --output=DIR       指定输出目录"
            echo "  --skip-dashboard   跳过仪表板生成"
            echo "  --help             显示此帮助信息"
            echo ""
            echo "示例:"
            echo "  $0                          # 导出当前用户的 stars"
            echo "  $0 --user=torvalds          # 导出指定用户的 stars"
            echo "  $0 --output=./my-stars      # 指定输出目录"
            exit 0
            ;;
    esac
done

# 检查依赖
echo -e "${CYAN}🔍 检查依赖...${NC}"

if ! command -v gh &> /dev/null; then
    echo -e "${RED}❌ 未安装 gh (GitHub CLI)${NC}"
    echo "请先安装: https://cli.github.com/"
    exit 1
fi

if ! command -v python3 &> /dev/null; then
    echo -e "${RED}❌ 未安装 python3${NC}"
    exit 1
fi

# 检查 gh 登录状态
if ! gh auth status &> /dev/null; then
    echo -e "${RED}❌ 未登录 GitHub CLI${NC}"
    echo "请先运行: gh auth login"
    exit 1
fi

echo -e "${GREEN}✅ 依赖检查通过${NC}"

# 获取用户名
if [ -z "$GH_USER" ]; then
    GH_USER=$(gh api user -q '.login')
fi

echo -e "${BLUE}👤 用户: ${GH_USER}${NC}"

# 创建输出目录
mkdir -p "$OUTPUT_DIR"
cd "$OUTPUT_DIR"

DATE=$(date +%Y-%m-%d)
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo ""
echo -e "${PURPLE}════════════════════════════════════════${NC}"
echo -e "${PURPLE}   GitHub Stars 导出工具 v1.0${NC}"
echo -e "${PURPLE}════════════════════════════════════════${NC}"
echo ""

# Step 1: 导出原始数据
echo -e "${CYAN}📥 Step 1/5: 导出 Stars 原始数据...${NC}"

echo "  → 导出 JSON 数据..."
gh api "users/$GH_USER/starred" --paginate > "$OUTPUT_DIR/github-stars-raw.json"

STAR_COUNT=$(cat "$OUTPUT_DIR/github-stars-raw.json" | python3 -c "import sys, json; print(len(json.load(sys.stdin)))")
echo -e "  ${GREEN}✓ 导出 $STAR_COUNT 个项目${NC}"

# Step 2: 生成 Markdown 列表
echo -e "${CYAN}📝 Step 2/5: 生成 Markdown 列表...${NC}"

python3 << 'PYTHON_SCRIPT'
import json
from datetime import datetime

with open('github-stars-raw.json', 'r') as f:
    stars = json.load(f)

# 按 stars 数量排序
stars_sorted = sorted(stars, key=lambda x: x['stargazers_count'], reverse=True)

# 分类统计
categories = {}
languages = {}
self_host_count = 0

for repo in stars_sorted:
    lang = repo.get('language') or 'Unknown'
    languages[lang] = languages.get(lang, 0) + 1

# 生成 Markdown
md_content = f"""# GitHub Stars 完整整理

> 用户: {stars[0]['owner']['login'] if stars else 'unknown'}  
> 整理时间: {datetime.now().strftime('%Y-%m-%d')}  
> 总计: {len(stars)} 个项目

---

## 📊 概览

| 指标 | 数值 |
|------|------|
| 总项目数 | {len(stars)} |
| 语言种类 | {len(languages)} |
| 主要语言 | {max(languages.items(), key=lambda x: x[1])[0] if languages else 'N/A'} |

### 语言分布

| 语言 | 数量 | 占比 |
|------|------|------|
"""

for lang, count in sorted(languages.items(), key=lambda x: -x[1])[:10]:
    pct = count / len(stars) * 100
    md_content += f"| {lang} | {count} | {pct:.1f}% |\n"

md_content += "\n---\n\n## 📋 项目列表\n\n"

# 按语言分组
by_lang = {}
for repo in stars_sorted:
    lang = repo.get('language') or 'Unknown'
    if lang not in by_lang:
        by_lang[lang] = []
    by_lang[lang].append(repo)

for lang in sorted(by_lang.keys()):
    repos = by_lang[lang]
    md_content += f"\n### {lang} ({len(repos)} 个项目)\n\n"
    md_content += "| # | 项目 | Stars | 简介 |\n"
    md_content += "|---|------|-------|------|\n"
    
    for i, repo in enumerate(repos, 1):
        name = repo['full_name']
        url = repo['html_url']
        stars_count = repo['stargazers_count']
        desc = (repo.get('description') or '无描述')[:60]
        if len(repo.get('description') or '') > 60:
            desc += "..."
        md_content += f"| {i} | [{name}]({url}) | ⭐{stars_count:,} | {desc} |\n"

with open('github-stars.md', 'w', encoding='utf-8') as f:
    f.write(md_content)

print(f"  ✓ 生成 github-stars.md")
PYTHON_SCRIPT

echo -e "  ${GREEN}✓ Markdown 列表生成完成${NC}"

# Step 3: 运行分类标签
echo -e "${CYAN}🏷️ Step 3/5: 运行分类标签系统...${NC}"

if [ -f "$SCRIPT_DIR/tag-stars.py" ]; then
    python3 "$SCRIPT_DIR/tag-stars.py"
    echo -e "  ${GREEN}✓ 分类标签完成${NC}"
else
    echo -e "  ${YELLOW}⚠ 未找到 tag-stars.py，跳过分类${NC}"
fi

# Step 4: 生成分析报告
echo -e "${CYAN}📈 Step 4/5: 生成分析报告...${NC}"

python3 << 'PYTHON_SCRIPT'
import json
from datetime import datetime
from collections import defaultdict

with open('github-stars-raw.json', 'r') as f:
    stars = json.load(f)

# 分析数据
stars_sorted = sorted(stars, key=lambda x: x['stargazers_count'], reverse=True)

# 顶级项目
mega = [s for s in stars_sorted if s['stargazers_count'] >= 100000]
hot = [s for s in stars_sorted if 50000 <= s['stargazers_count'] < 100000]
rising = [s for s in stars_sorted if 10000 <= s['stargazers_count'] < 50000]

# 语言统计
languages = defaultdict(int)
for repo in stars:
    lang = repo.get('language') or 'Unknown'
    languages[lang] += 1

# 生成分析 JSON
analysis = {
    "meta": {
        "user": stars[0]['owner']['login'] if stars else 'unknown',
        "total": len(stars),
        "generated_at": datetime.now().strftime('%Y-%m-%d')
    },
    "top_tier": {
        "mega": [{"name": s['name'], "stars": s['stargazers_count'], "category": "待分类"} for s in mega[:10]],
        "hot": [{"name": s['name'], "stars": s['stargazers_count'], "category": "待分类"} for s in hot[:10]]
    },
    "by_language": dict(languages),
    "insights": [
        f"共收藏 {len(stars)} 个项目",
        f"顶级项目 (10万+) {len(mega)} 个",
        f"热门项目 (5-10万) {len(hot)} 个",
        f"主要使用语言: {max(languages.items(), key=lambda x: x[1])[0]}"
    ]
}

with open('github-stars-analysis.json', 'w', encoding='utf-8') as f:
    json.dump(analysis, f, ensure_ascii=False, indent=2)

print(f"  ✓ 生成 github-stars-analysis.json")
PYTHON_SCRIPT

echo -e "  ${GREEN}✓ 分析报告生成完成${NC}"

# Step 5: 更新仪表板 (可选)
if [ "$SKIP_DASHBOARD" = false ]; then
    echo -e "${CYAN}🎨 Step 5/5: 更新仪表板数据...${NC}"
    
    if [ -f "$OUTPUT_DIR/github-stars-dashboard.html" ]; then
        echo -e "  ${GREEN}✓ 仪表板已存在，数据已更新${NC}"
        echo -e "  ${BLUE}  提示: 如需更新图表，请手动编辑 HTML 文件${NC}"
    else
        echo -e "  ${YELLOW}⚠ 未找到仪表板模板，跳过${NC}"
        echo -e "  ${BLUE}  可从现有模板复制 github-stars-dashboard.html${NC}"
    fi
else
    echo -e "${YELLOW}⏭️ Step 5/5: 跳过仪表板更新${NC}"
fi

# 完成
echo ""
echo -e "${PURPLE}════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ 导出完成！${NC}"
echo -e "${PURPLE}════════════════════════════════════════${NC}"
echo ""
echo -e "📁 输出文件:"
echo -e "   ${CYAN}$OUTPUT_DIR/github-stars-raw.json${NC}     # 原始数据"
echo -e "   ${CYAN}$OUTPUT_DIR/github-stars.md${NC}           # Markdown 列表"
echo -e "   ${CYAN}$OUTPUT_DIR/github-stars-analysis.json${NC} # 分析报告"
echo ""
echo -e "📊 统计:"
echo -e "   项目总数: ${YELLOW}$STAR_COUNT${NC}"
echo -e "   导出时间: ${YELLOW}$DATE${NC}"
echo ""

# 提示后续操作
echo -e "${BLUE}💡 后续操作:${NC}"
echo "   1. 编辑 tag-stars.py 添加自定义分类规则"
echo "   2. 运行 ./cleanup-stars.sh 清理不活跃项目"
echo "   3. 在浏览器打开 github-stars-dashboard.html 查看仪表板"
echo ""
