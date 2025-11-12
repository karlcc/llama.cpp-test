# AGENTS.md

This file provides guidance to Coding Agents when working with code in this repository.

## Project Overview

This is a llama.cpp multi-backend build and benchmark system configured for Apple Silicon. The project builds both Metal and Vulkan backends from source for performance comparison, providing local LLM inference servers with OpenAI-compatible REST APIs.

## Architecture

### Source Management
- **llama.cpp source**: NOT tracked in git (ignored via `.gitignore`)
- **Source sync**: Automatically cloned/updated from GitHub via `make sync-source`
- **Repository**: https://github.com/ggerganov/llama.cpp
- **Build system**: Builds from `./llama.cpp/` → outputs to `./build/`

### Build Configuration
- **Source Directory**: `./llama.cpp/` (git-ignored, synced from GitHub)
- **Build Outputs**: `./build/vulkan/` and `./build/metal/` (at project root)
- **Vulkan Backend**: Built with `GGML_VULKAN=ON`, Metal disabled
- **Metal Backend**: Built with `GGML_METAL=ON`, Vulkan disabled

### Server Configuration
- **Vulkan Server**: Port 8081, GPU-accelerated via Vulkan/MoltenVK
- **Metal Server**: Port 8082, GPU-accelerated via Metal (native Apple Silicon)
- **Model**: Gemma-3 1B (Q4_K_M quantized) cached at `~/Library/Caches/llama.cpp/`
- **Process Management**: PID-based tracking via `.pids/vulkan.pid` and `.pids/metal.pid`

### Key Components
- **Makefile**: Multi-backend build system with source sync from GitHub
- **llama-server**: HTTP servers (Vulkan and Metal variants)
- **llama-bench**: Benchmark tools for performance comparison
- **Build automation**: Automatic source cloning/updating before builds

## Common Commands

### Source Management
```bash
make sync-source    # Clone/update llama.cpp from GitHub
                    # (automatically runs on first build if missing)
```

### Build Commands
```bash
make build          # Build both Vulkan and Metal backends
make build-vulkan   # Build Vulkan backend only
make build-metal    # Build Metal backend only
make rebuild-all    # Clean and rebuild everything
make clean          # Remove build directories
```

### Server Management
```bash
make start          # Start Metal server (default, port 8082)
make start-vulkan   # Start Vulkan server (port 8081)
make start-metal    # Start Metal server (port 8082)
make stop           # Stop all servers
make stop-vulkan    # Stop Vulkan server
make stop-metal     # Stop Metal server
make status         # Check server status
make logs-vulkan    # Tail Vulkan server logs
make logs-metal     # Tail Metal server logs
```

### Benchmarking
```bash
make bench              # Run comparative benchmark (both backends)
make benchmark-all      # Run one Metal + one Vulkan benchmark
make benchmark-vulkan   # Run Vulkan benchmark only
make benchmark-metal    # Run Metal benchmark only
make benchmark-compare  # Detailed side-by-side comparison
```

### Testing & Info
```bash
make test           # Test both servers with API requests
make test-vulkan    # Test Vulkan server
make test-metal     # Test Metal server
make info           # Display system and build information
make config         # Show current configuration
```

### Configuration Variables (Makefile:35-43)
- `MODEL_PATH`: Path to GGUF model file (default: cached Gemma-3 1B)
- `VULKAN_PORT`: Vulkan server port (default: 8081)
- `METAL_PORT`: Metal server port (default: 8082)
- `CTX_SIZE`: Context window size (default: 4096 tokens)
- `N_PARALLEL`: Concurrent user support (default: 4)
- `GPU_LAYERS`: GPU offload layers, 99 = all layers (default: 99)

## Server Endpoints

### Vulkan Server (Port 8081)
- **Web UI**: http://localhost:8081
- **Chat Completions**: `POST http://localhost:8081/v1/chat/completions`
- **Health Check**: `GET http://localhost:8081/health`

### Metal Server (Port 8082)
- **Web UI**: http://localhost:8082
- **Chat Completions**: `POST http://localhost:8082/v1/chat/completions`
- **Health Check**: `GET http://localhost:8082/health`

### Example API Request
```bash
curl http://localhost:8082/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemma-3-1b-it",
    "messages": [{"role": "user", "content": "Hello!"}],
    "temperature": 0.7,
    "max_tokens": 100
  }'
```

## Model Management

### Downloading Models
Models are automatically downloaded and cached when using the `-hf` flag with llama-cli:
```bash
# Using the built Vulkan or Metal binaries
./build/vulkan/bin/llama-cli -hf ggml-org/gemma-3-1b-it-GGUF
# OR
./build/metal/bin/llama-cli -hf ggml-org/gemma-3-1b-it-GGUF
```

Or use the Makefile target:
```bash
make download-model  # Uses Vulkan build to download model
```

Cache location: `~/Library/Caches/llama.cpp/`

### Using Custom Models
Update `MODEL_PATH` in Makefile or create `Makefile.local`:
```make
MODEL_PATH = /path/to/your/model.gguf
```

## Dependencies

### Required
- **Git**: For cloning llama.cpp source
- **CMake**: Build system (install via `brew install cmake`)
- **Vulkan SDK**: For Vulkan backend (`brew install vulkan-headers vulkan-loader molten-vk`)
- **Platform**: macOS with Apple Silicon (Metal GPU support)

### Automatically Managed
- **llama.cpp source**: Cloned/updated automatically via `make sync-source`
- **Build tools**: CMake handles compilation and dependencies

## Hardware Acceleration

This project builds both backends for comparison:

### Metal Backend (Native)
- Apple's native GPU framework for Apple Silicon
- Best performance on M1/M2/M3 chips
- No translation layer overhead
- Default server port: 8082

### Vulkan Backend (Cross-Platform)
- Uses MoltenVK translation layer (Vulkan → Metal)
- Cross-platform compatibility
- Slight overhead due to translation
- Default server port: 8081

### Performance Comparison
Use `make bench` or `make benchmark-compare` to compare both backends on your hardware.

## Build Process

The Makefile automates the entire build process:

1. **Source Sync**: `make sync-source` clones or updates llama.cpp from GitHub
2. **Automatic Check**: Build targets automatically run `check-source` which calls `sync-source` if needed
3. **Separate Builds**: Vulkan and Metal are built in isolated directories
4. **Build Output**: Binaries placed in `./build/vulkan/bin/` and `./build/metal/bin/`

### Build Workflow
```bash
# First time setup (or manual update)
make sync-source    # Clone llama.cpp from GitHub

# Build everything (automatically syncs if missing)
make build          # Builds both Vulkan and Metal backends

# Or build individually
make build-vulkan   # Only Vulkan backend
make build-metal    # Only Metal backend

# Clean and rebuild
make clean          # Remove build directories
make rebuild-all    # Clean + build both backends
```

### Build Directories
- **Source**: `./llama.cpp/` (git-ignored, synced from GitHub)
- **Vulkan Build**: `./build/vulkan/` (CMake build with GGML_VULKAN=ON)
- **Metal Build**: `./build/metal/` (CMake build with GGML_METAL=ON)
- **Results**: `./benchmark-results/` (benchmark outputs)
- **Logs**: `./logs/` (server logs)

## Troubleshooting

### Source not found
```bash
make sync-source  # Manually clone llama.cpp
```

### Server won't start
1. Check if another instance is running: `make status`
2. Review logs: `make logs-vulkan` or `make logs-metal`
3. Verify model exists: `ls -lh ~/Library/Caches/llama.cpp/*.gguf`

### Port already in use
Edit port variables in Makefile or create `Makefile.local`:
```make
VULKAN_PORT = 9081
METAL_PORT = 9082
```

### GPU not detected
Check system information:
```bash
make info  # Should show Metal GPU for Apple Silicon
```

### Build failures
1. Ensure dependencies installed: `brew install cmake vulkan-headers vulkan-loader molten-vk`
2. Clean and rebuild: `make clean && make build`
3. Check llama.cpp source is valid: `cd llama.cpp && git status`

## Workflow Examples

### Quick Start (New Machine)
```bash
# Everything in one command
make build          # Clones source + builds both backends

# Start Metal server and test
make start-metal
make test-metal

# Run benchmark comparison
make bench
```

### Development Workflow
```bash
# Update llama.cpp to latest
make sync-source

# Rebuild with latest changes
make rebuild-all

# Start both servers for testing
make start-vulkan
make start-metal
make status

# Compare performance
make benchmark-compare
```

### Custom Configuration
```bash
# Create local config (not tracked in git)
cat > Makefile.local << 'EOF'
MODEL_PATH = ~/my-models/custom-model.gguf
VULKAN_PORT = 9081
METAL_PORT = 9082
GPU_LAYERS = 50
EOF

# Build with custom config
make build
make start
```

## Reference Documentation

For detailed llama.cpp documentation, see the official repository:
- **GitHub**: https://github.com/ggerganov/llama.cpp
- **Examples**: See `./llama.cpp/examples/` after running `make sync-source`
- **Server API**: OpenAI-compatible REST API documentation in llama.cpp repo
