#!/data/data/com.termux/files/usr/bin/bash
# Push pearl-indexer to GitHub

cd ~/pearl-indexer || exit 1

echo "🔧 Inisialisasi git..."
git init

echo "📁 Menambahkan file..."
git add .

echo "💾 Commit..."
git commit -m "init"

echo "🌿 Rename branch ke main..."
git branch -M main

echo "🔗 Menghubungkan ke GitHub..."
git remote add origin https://github.com/rizkir443/pearl-indexer.git 2>/dev/null || echo "Remote sudah ada"

echo "🚀 Push ke GitHub..."
git push -u origin main

echo "✅ Selesai!"
