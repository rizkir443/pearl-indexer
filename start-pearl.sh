#!/data/data/com.termux/files/usr/bin/bash
# Start-all script for Pearl Indexer + Tunnel + Auto URL update
# Usage: ./start-pearl.sh

set -e

# Checkout location of this repo on the device. The helper scripts
# (push-github.sh / fix-push.sh) clone it as ~/pearl-indexer, so use the
# same path here instead of a different ~/indexer directory.
INDEXER_DIR="$HOME/pearl-indexer"
if [ ! -d "$INDEXER_DIR" ]; then
  echo "❌ Indexer checkout not found at $INDEXER_DIR"
  echo "   Clone this repo there first, then re-run ./start-pearl.sh"
  exit 1
fi

echo "🚀 Starting Pearl services..."
echo ""

# 0. Stop old processes first
echo "[1/6] 🛑 Stopping old processes..."
pkill -f "cloudflared tunnel" 2>/dev/null || true
pkill -f "node.*cli.js serve" 2>/dev/null || true
sleep 2
echo "  ✅ Old processes stopped"

# 1. Wake lock
echo "[2/6] 🔒 Wake lock..."
termux-wake-lock
echo "  ✅ Wake lock held"

# 2. Start Cloudflared Tunnel FIRST (to get URL)
echo "[3/6] 🌐 Starting Cloudflared tunnel..."
rm -f ~/cloudflared.log
cloudflared tunnel --url http://localhost:3000 > ~/cloudflared.log 2>&1 &
TUNNEL_PID=$!
echo "  ⏳ Waiting for tunnel URL..."

# Wait for tunnel URL (up to 30 seconds)
TUNNEL_URL=""
for i in {1..15}; do
  sleep 2
  TUNNEL_URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' ~/cloudflared.log 2>/dev/null | head -1)
  if [ -n "$TUNNEL_URL" ]; then
    echo "  ✅ Tunnel URL: $TUNNEL_URL"
    break
  fi
  echo "  ⏳ Waiting... ($((i*2))s)"
done

if [ -z "$TUNNEL_URL" ]; then
  echo "  ⚠️  Could not detect tunnel URL - check ~/cloudflared.log"
  echo "     Continuing without URL update..."
fi

# 3. Update .env with new tunnel URL
echo "[4/6] 🔄 Updating config with new URL..."
INDEXER_ENV="$INDEXER_DIR/.env"
if [ -n "$TUNNEL_URL" ] && [ -f "$INDEXER_ENV" ]; then
  # Check if URL changed
  OLD_URL=$(grep "^PRL20_OPERATOR_PUBLIC_URL=" "$INDEXER_ENV" | cut -d= -f2-)
  if [ "$OLD_URL" != "$TUNNEL_URL" ]; then
    # Use Python to safely update the env file
    python3 -c "
import re
with open('$INDEXER_ENV', 'r') as f:
    content = f.read()
new_content = re.sub(
    r'^PRL20_OPERATOR_PUBLIC_URL=.*$',
    'PRL20_OPERATOR_PUBLIC_URL=$TUNNEL_URL',
    content,
    flags=re.MULTILINE
)
with open('$INDEXER_ENV', 'w') as f:
    f.write(new_content)
"
    echo "  ✅ URL updated: $OLD_URL → $TUNNEL_URL"
  else
    echo "  ✅ URL unchanged: $TUNNEL_URL"
  fi
else
  echo "  ⚠️  Skipping URL update"
fi

# 4. Start Indexer (picks up fresh .env)
echo "[5/6] 📡 Starting Indexer API..."
cd "$INDEXER_DIR"
npm run indexer:serve > ~/indexer-api.log 2>&1 &
INDEXER_PID=$!
echo "  ⏳ Waiting for indexer..."

# Wait for indexer to be ready (up to 60 seconds)
INDEXER_READY=false
for i in {1..20}; do
  sleep 3
  if curl -s --connect-timeout 2 http://127.0.0.1:3000/ > /dev/null 2>&1; then
    INDEXER_READY=true
    echo "  ✅ Indexer API ready on port 3000 (PID: $INDEXER_PID)"
    break
  fi
  echo "  ⏳ Waiting for indexer... ($((i*3))s)"
done

# 5. Verify everything
echo "[6/6] 🔍 Verifying..."
sleep 2

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ "$INDEXER_READY" = true ]; then
  STATUS=$(curl -s http://127.0.0.1:3000/indexer/status 2>/dev/null)
  HEIGHT=$(echo "$STATUS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('indexedHeight','?'))" 2>/dev/null || echo "?")
  WELLKNOWN_URL=$(curl -s http://127.0.0.1:3000/.well-known/pearlscriptions-indexer.json 2>/dev/null | python3 -c "import sys,json; print(json.load(sys.stdin).get('operator',{}).get('publicUrl','N/A'))" 2>/dev/null || echo "N/A")
  
  echo "  ✅ Indexer        : Running (height: $HEIGHT)"
  echo "  ✅ Tunnel         : $TUNNEL_URL"
  echo "  ✅ Well-Known URL : $WELLKNOWN_URL"
  
  if [ -n "$TUNNEL_URL" ] && [ "$WELLKNOWN_URL" != "$TUNNEL_URL" ] && [ "$WELLKNOWN_URL" != "N/A" ]; then
    echo ""
    echo "  ⚠️  WARNING: Well-known URL mismatch!"
    echo "     Config: $TUNNEL_URL"
    echo "     Served: $WELLKNOWN_URL"
    echo "     Restarting indexer to pick up config..."
    pkill -f "node.*cli.js serve" 2>/dev/null || true
    sleep 2
    cd "$INDEXER_DIR"
    npm run indexer:serve > ~/indexer-api.log 2>&1 &
    sleep 5
    echo "  ✅ Indexer restarted"
  fi
else
  echo "  ❌ Indexer not responding - check ~/indexer-api.log"
fi

echo ""
echo "🎉 Done! Public URL: $TUNNEL_URL"
echo ""
echo "📝 Useful commands:"
echo "   tail -f ~/indexer-api.log"
echo "   tail -f ~/cloudflared.log"
echo "   ./stop-pearl.sh"
