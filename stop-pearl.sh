#!/data/data/com.termux/files/usr/bin/bash
# Stop-all script for Pearl services
# Usage: ./stop-pearl.sh

echo "🛑 Stopping Pearl services..."

# Kill cloudflared
echo "[1/3] 🌐 Stopping Cloudflared tunnel..."
pkill -f "cloudflared tunnel" 2>/dev/null && echo "  ✅ Cloudflared stopped" || echo "  ⚠️  No cloudflared running"

# Kill indexer
echo "[2/3] 📡 Stopping Indexer API..."
pkill -f "node.*cli.js serve" 2>/dev/null && echo "  ✅ Indexer stopped" || echo "  ⚠️  No indexer running"

# Release wake lock
echo "[3/3] 🔓 Releasing wake lock..."
termux-wake-unlock 2>/dev/null && echo "  ✅ Wake lock released" || echo "  ⚠️  Wake lock released"

echo ""
echo "✅ All services stopped!"
