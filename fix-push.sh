#!/data/data/com.termux/files/usr/bin/bash
# Fix git config dan push ulang

cd ~/pearl-indexer || exit 1

echo "⚙️ Setup git identity..."
git config --global user.email "alkucluki99@gmail.com"
git config --global user.name "Rizki Ramdani"

echo "💾 Commit ulang..."
git add .
git commit -m "init"

echo "🚀 Push ke GitHub..."
git push -u origin main

echo "✅ Done! Cek https://github.com/rizkir443/pearl-indexer"
