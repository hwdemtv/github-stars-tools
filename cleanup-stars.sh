#!/bin/bash
# GitHub Stars 清理脚本
# 生成时间: 2026-04-02
# 项目总数: 155
# 不活跃项目: 8

echo "🧹 GitHub Stars 清理工具"
echo "========================"

# 已归档项目（强烈建议删除）
echo ""
echo "📦 已归档项目 (2个):"
echo "  - LLM-Red-Team/jimeng-free-api (⭐1109)"
echo "  - LonamiWebs/Telethon (⭐11918)"
echo ""
read -p "是否删除已归档项目? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "删除 jimeng-free-api..."
    gh api --method DELETE /user/starred/LLM-Red-Team/jimeng-free-api 2>/dev/null && echo "✅ 已删除" || echo "❌ 删除失败"
    echo "删除 Telethon..."
    gh api --method DELETE /user/starred/LonamiWebs/Telethon 2>/dev/null && echo "✅ 已删除" || echo "❌ 删除失败"
fi

# 长期不活跃项目（可选删除）
echo ""
echo "⚠️  长期不活跃项目 (6个，超过1年无更新):"
echo "  1. longmix/wordpress-to-app (⭐64, 946天无更新)"
echo "  2. reuseman/flashcards-obsidian (⭐1045, 906天无更新)"
echo "  3. peng-zhihui/Dummy-Robot (⭐14753, 748天无更新)"
echo "  4. aiwaves-cn/RecurrentGPT (⭐1003, 686天无更新)"
echo "  5. BlankSourceCode/obs-zoom-to-mouse (⭐1079, 663天无更新)"
echo "  6. alwxkxk/soft-and-hard (⭐1651, 427天无更新)"
echo ""
read -p "是否删除长期不活跃项目? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    gh api --method DELETE /user/starred/longmix/wordpress-to-app
    gh api --method DELETE /user/starred/reuseman/flashcards-obsidian
    gh api --method DELETE /user/starred/peng-zhihui/Dummy-Robot
    gh api --method DELETE /user/starred/aiwaves-cn/RecurrentGPT
    gh api --method DELETE /user/starred/BlankSourceCode/obs-zoom-to-mouse
    gh api --method DELETE /user/starred/alwxkxk/soft-and-hard
    echo "✅ 全部删除完成"
fi

echo ""
echo "🎉 清理完成！"
