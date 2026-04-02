#!/usr/bin/env python3
"""
GitHub Stars 分类标签系统
自动为 Star 的项目添加分类标签
"""

import json
import re
import os
from pathlib import Path

# 获取脚本所在目录
SCRIPT_DIR = Path(__file__).parent.absolute()

# 从 markdown 提取项目
md_path = SCRIPT_DIR / 'github-stars.md'
if not md_path.exists():
    print(f"❌ 未找到 github-stars.md，请先运行 export-stars.sh")
    exit(1)

with open(md_path, 'r', encoding='utf-8') as f:
    content = f.read()

# 标签体系设计
TAG_SYSTEM = {
    # 核心分类
    "ai-agent": "AI Agent / 自主代理",
    "llm-api": "LLM / API / 模型服务",
    "ai-video": "AI 视频 / 数字人",
    "ai-image": "AI 图像生成",
    "content-creation": "内容创作工具",
    "wechat": "微信生态",
    "automation": "自动化 / 爬虫",
    "dev-tools": "开发工具",
    "knowledge-mgmt": "知识管理",
    
    # 价值标签
    "⭐mega": "10万+ stars 顶级项目",
    "⭐hot": "5-10万 stars 热门项目",
    "⭐rising": "快速增长项目",
    "💎gem": "隐藏宝藏项目",
    
    # 语言标签
    "lang:python": "Python 项目",
    "lang:typescript": "TypeScript 项目",
    "lang:rust": "Rust 项目",
    "lang:go": "Go 项目",
    
    # 状态标签
    "status:active": "活跃维护中",
    "status:archived": "已归档",
    "status:stale": "长期无更新",
    
    # 用途标签
    "self-host": "可自托管",
    "no-code": "无代码/低代码",
    "open-core": "开源核心模式",
}

# 项目分类规则
PROJECT_TAGS = {
    # AI Agent
    "openclaw/openclaw": ["ai-agent", "⭐mega", "self-host", "lang:typescript"],
    "cline/cline": ["ai-agent", "⭐hot", "lang:typescript"],
    "FoundationAgents/OpenManus": ["ai-agent", "⭐hot", "lang:python", "self-host"],
    "lobehub/lobehub": ["ai-agent", "⭐hot", "lang:typescript"],
    "khoj-ai/khoj": ["ai-agent", "⭐rising", "lang:python", "self-host"],
    "ChromeDevTools/chrome-devtools-mcp": ["ai-agent", "lang:typescript"],
    "Fosowl/agenticSeek": ["ai-agent", "lang:python", "self-host", "💎gem"],
    "zai-org/Open-AutoGLM": ["ai-agent", "lang:python"],
    "camel-ai/owl": ["ai-agent", "lang:python"],
    "666ghj/BettaFish": ["ai-agent", "lang:python"],
    "AstrBotDevs/AstrBot": ["ai-agent", "lang:python", "self-host"],
    
    # LLM/API
    "xtekky/gpt4free": ["llm-api", "⭐hot", "lang:python", "self-host"],
    "songquanpeng/one-api": ["llm-api", "self-host", "lang:javascript"],
    "QuantumNous/new-api": ["llm-api", "self-host", "lang:go"],
    "LLM-Red-Team/deepseek-free-api": ["llm-api", "lang:typescript"],
    "HanaokaYuzu/Gemini-API": ["llm-api", "lang:python"],
    "LLM-Red-Team/jimeng-free-api": ["llm-api", "lang:typescript", "status:archived"],
    
    # AI 视频/数字人
    "WEIFENG2333/VideoCaptioner": ["ai-video", "lang:python", "💎gem"],
    "lipku/LiveTalking": ["ai-video", "lang:python", "self-host"],
    "saturndec/waoowaoo": ["ai-video", "lang:typescript", "💎gem"],
    "MemeCalculate/moyin-creator": ["ai-video", "lang:typescript", "💎gem"],
    "kleinlee/DH_live": ["ai-video", "lang:python", "self-host"],
    "chn-lee-yumi/MaterialSearch": ["ai-video", "lang:html", "💎gem", "self-host"],
    
    # AI 图像
    "ZHO-ZHO-ZHO/ComfyUI-Workflows-ZHO": ["ai-image", "self-host"],
    "yolain/ComfyUI-Yolain-Workflows": ["ai-image", "self-host"],
    
    # 内容创作
    "obsidian-digital-garden": ["content-creation", "lang:typescript"],
    "secure-77/Perlite": ["content-creation", "lang:css", "self-host"],
    "reuseman/flashcards-obsidian": ["content-creation", "lang:typescript", "status:stale"],
    "xigua222/ObShare": ["content-creation", "lang:typescript"],
    
    # 微信生态
    "wangrongding/wechat-bot": ["wechat", "lang:javascript", "self-host"],
    "wechatsync/Wechatsync": ["wechat", "lang:typescript"],
    "WeChatPadPro/WeChatPadPro": ["wechat", "self-host"],
    "freestylefly/openclaw-wechat": ["wechat", "lang:typescript"],
    "geekjourneyx/md2wechat-skill": ["wechat", "lang:go"],
    "oaker-io/wewrite": ["wechat", "lang:python"],
    "rachelos/we-mp-rss": ["wechat", "lang:python", "💎gem"],
    
    # 自动化/爬虫
    "NaiboWang/EasySpider": ["automation", "⭐hot", "lang:javascript", "no-code"],
    "JoeanAmier/XHS-Downloader": ["automation", "lang:python"],
    "BetaStreetOmnis/xhs_ai_publisher": ["automation", "wechat", "lang:python"],
    
    # 开发工具
    "521xueweihan/HelloGitHub": ["dev-tools", "⭐mega"],
    "macrozheng/mall": ["dev-tools", "⭐hot", "lang:java"],
    "1c7/chinese-independent-developer": ["dev-tools"],
    "HeyPuter/puter": ["dev-tools", "⭐rising", "lang:javascript", "self-host"],
    "CapSoftware/Cap": ["dev-tools", "lang:typescript"],
    "xushengfeng/eSearch": ["dev-tools", "lang:typescript"],
    
    # 知识管理
    "AppFlowy-IO/AppFlowy": ["knowledge-mgmt", "⭐hot", "lang:dart", "self-host"],
    "RSSNext/Folo": ["knowledge-mgmt", "⭐rising", "lang:typescript", "self-host"],
    "jackyzha0/quartz": ["knowledge-mgmt", "lang:typescript", "self-host"],
    "appdev/siyuan-unlock": ["knowledge-mgmt", "lang:typescript", "self-host"],
    
    # 资源聚合
    "sindresorhus/awesome": ["⭐mega"],
    "practical-tutorials/project-based-learning": ["⭐mega"],
    
    # 特殊标记
    "peng-zhihui/Dummy-Robot": ["dev-tools", "⭐rising", "status:stale"],  # 稚晖民项目
    "peng-zhihui/Dummy-Robot": ["lang:c"],
}

# 提取所有项目
projects = re.findall(r'https://github\.com/([a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+)', content)
projects = list(set(projects))

# 为未分类项目自动标记
auto_tags = {}
for repo in projects:
    if repo not in PROJECT_TAGS:
        tags = []
        repo_lower = repo.lower()
        md_context = content[content.find(repo):content.find(repo)+200] if repo in content else ""
        
        # 语言推断
        if "python" in md_context.lower():
            tags.append("lang:python")
        elif "typescript" in md_context.lower():
            tags.append("lang:typescript")
        elif "go" in md_context.lower() and "javascript" not in md_context.lower():
            tags.append("lang:go")
        elif "rust" in md_context.lower():
            tags.append("lang:rust")
        
        # 关键词推断
        if any(kw in repo_lower for kw in ["bot", "agent", "automation"]):
            tags.append("ai-agent")
        if any(kw in repo_lower for kw in ["api", "llm", "gpt", "claude"]):
            tags.append("llm-api")
        if any(kw in repo_lower for kw in ["video", "stream", "live"]):
            tags.append("ai-video")
        if any(kw in repo_lower for kw in ["wechat", "mp-", "weixin"]):
            tags.append("wechat")
            
        if tags:
            auto_tags[repo] = tags

# 合并
all_tags = {**PROJECT_TAGS, **auto_tags}

# 输出结果
print("=" * 80)
print("🏷️  GitHub Stars 分类标签系统")
print("=" * 80)

print("\n📊 标签统计:")
tag_counts = {}
for tags in all_tags.values():
    for tag in tags:
        tag_counts[tag] = tag_counts.get(tag, 0) + 1

for tag, count in sorted(tag_counts.items(), key=lambda x: -x[1])[:20]:
    desc = TAG_SYSTEM.get(tag, "")
    print(f"  {tag:20} {count:3} 个项目  {desc}")

print(f"\n✅ 已分类: {len(all_tags)} / {len(projects)} 个项目")
print(f"⚠️  未分类: {len(projects) - len(all_tags)} 个项目")

# 保存 JSON
output = {
    "tag_system": TAG_SYSTEM,
    "project_tags": all_tags,
    "stats": tag_counts
}

output_path = SCRIPT_DIR / 'star-tags.json'
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(output, f, ensure_ascii=False, indent=2)

print(f"\n📁 已保存到 {output_path}")

# 生成 gh 命令
print("\n" + "=" * 80)
print("🔧 批量添加标签命令示例:")
print("=" * 80)
print("""
# 使用 GitHub CLI 批量添加标签
# 注意：这会为项目仓库添加 topics，而不是你的 stars

# 示例：为 openclaw 添加标签
gh api repos/openclaw/openclaw/topics \
  -X PUT \
  -H "Accept: application/vnd.github.v3+json" \\
  -f names='["ai-agent", "personal-assistant", "automation"]'
""")

# 生成个人分类视图
print("\n" + "=" * 80)
print("📂 你的 Stars 分类视图:")
print("=" * 80)

categories = {}
for repo, tags in all_tags.items():
    for tag in tags:
        if not tag.startswith("lang:") and not tag.startswith("status:") and not tag.startswith("⭐"):
            if tag not in categories:
                categories[tag] = []
            categories[tag].append(repo)

for cat in ["ai-agent", "llm-api", "ai-video", "ai-image", "wechat", "automation", "dev-tools", "knowledge-mgmt"]:
    if cat in categories:
        desc = TAG_SYSTEM.get(cat, "")
        print(f"\n🏷️  {cat} ({desc})")
        for repo in categories[cat][:5]:
            print(f"   • {repo}")
        if len(categories[cat]) > 5:
            print(f"   ... 还有 {len(categories[cat]) - 5} 个")
