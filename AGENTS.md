# AGENTS.md

This file provides guidance to Coding Agents when working with code in this repository.

## Project Overview

This is a llama.cpp web server deployment configured for Apple Silicon with Metal GPU backend. The project provides a local LLM inference server with an OpenAI-compatible REST API.

## Architecture

### Server Configuration
- **Backend**: Metal GPU (native Apple Silicon acceleration via `llama-server`)
- **Model**: Gemma-3 1B (Q4_K_M quantized) cached at `~/Library/Caches/llama.cpp/`
- **API**: OpenAI-compatible REST API at http://localhost:8080
- **Process Management**: PID-based tracking via `.llama-server.pid`

### Key Components
- **llama-server**: HTTP server providing chat completions, embeddings, and web UI
- **Makefile**: Primary interface for server lifecycle management
- **llms.txt**: Documentation reference for llama.cpp APIs and usage patterns

## Common Commands

### Server Management
```bash
make start     # Start server with Metal GPU backend (port 8080)
make stop      # Stop running server
make status    # Check if server is running
make restart   # Stop and restart server
make logs      # Tail server logs (llama-server.log)
make test      # Test server with sample chat completion request
make clean     # Remove logs and PID files
```

### Advanced Operations
```bash
make info      # Display available GPU devices and capabilities
make benchmark # Run performance benchmark on loaded model
```

### Server Configuration Variables (Makefile:4-12)
- `MODEL_PATH`: Path to GGUF model file (default: cached Gemma-3 1B)
- `PORT`: Server port (default: 8080)
- `CTX_SIZE`: Context window size (default: 4096 tokens)
- `N_PARALLEL`: Concurrent user support (default: 4)
- `GPU_LAYERS`: GPU offload layers, -1 = all layers (default: -1)

## Server Endpoints

- **Web UI**: http://localhost:8080
- **Chat Completions**: `POST http://localhost:8080/v1/chat/completions`
- **Health Check**: `GET http://localhost:8080/health`

### Example API Request
```bash
curl http://localhost:8080/v1/chat/completions \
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
Models are automatically downloaded and cached when using the `-hf` flag:
```bash
llama-cli -hf ggml-org/gemma-3-1b-it-GGUF
```

Cache location: `~/Library/Caches/llama.cpp/`

### Using Custom Models
Update `MODEL_PATH` in Makefile to point to your GGUF file:
```make
MODEL_PATH = /path/to/your/model.gguf
```

## Dependencies

- **llama.cpp**: Installed via Homebrew (`brew install llama.cpp`)
- **Required binaries**: `llama-server`, `llama-cli`, `llama-bench`
- **Platform**: macOS with Apple Silicon (Metal GPU support)

## Hardware Acceleration

This setup uses Metal (Apple's native GPU framework) rather than Vulkan:
- Metal provides better performance on Apple Silicon than Vulkan (which requires MoltenVK translation layer)
- GPU layers are automatically offloaded (`-ngl -1` means all layers to GPU)
- Check GPU status: `llama-server --list-devices`

## Building from Source (Vulkan Backend for Benchmarking)

To compile llama.cpp with Vulkan support for performance comparison:

### Prerequisites
```bash
# Install Vulkan SDK
brew install vulkan-headers vulkan-loader molten-vk

# Clone llama.cpp repository
git clone https://github.com/ggml-org/llama.cpp
cd llama.cpp
```

### Build with Vulkan
```bash
# Create build directory
mkdir -p build-vulkan
cd build-vulkan

# Configure with Vulkan support
cmake .. -DLLAMA_VULKAN=ON -DCMAKE_BUILD_TYPE=Release

# Compile
cmake --build . --config Release -j$(sysctl -n hw.ncpu)

# Binaries will be in: build-vulkan/bin/
```

### Build with Metal (for comparison)
```bash
mkdir -p build-metal
cd build-metal

cmake .. -DLLAMA_METAL=ON -DCMAKE_BUILD_TYPE=Release
cmake --build . --config Release -j$(sysctl -n hw.ncpu)
```

### Running Benchmarks
```bash
# Benchmark with Vulkan build
./build-vulkan/bin/llama-bench -m ~/Library/Caches/llama.cpp/*.gguf -o benchmark-vulkan.txt

# Benchmark with Metal build
./build-metal/bin/llama-bench -m ~/Library/Caches/llama.cpp/*.gguf -o benchmark-metal.txt

# Compare Metal vs Vulkan vs Homebrew version
./build-metal/bin/llama-bench -m <model> > metal-results.txt
./build-vulkan/bin/llama-bench -m <model> > vulkan-results.txt
llama-bench -m <model> > homebrew-results.txt
```

### Using Custom Built Server
```bash
# Run Vulkan-compiled server
./build-vulkan/bin/llama-server -m <model> --port 8081 -ngl -1

# Run Metal-compiled server
./build-metal/bin/llama-server -m <model> --port 8082 -ngl -1
```

## Troubleshooting

### Server won't start
1. Check if another instance is running: `make status`
2. Review logs: `make logs` or `cat llama-server.log`
3. Verify model exists: `ls -lh ~/Library/Caches/llama.cpp/*.gguf`

### Port already in use
Edit `PORT` variable in Makefile to use a different port.

### GPU not detected
Verify Metal support: `make info` (should show "Metal: Apple M*" device)

## Reference Documentation

The `llms.txt` file contains comprehensive llama.cpp API documentation including:
- CLI tools (`llama-cli`, `llama-server`, `llama-bench`)
- Model conversion and quantization
- Grammar-based constrained generation
- Language bindings (Python, JavaScript, Rust, Go)
