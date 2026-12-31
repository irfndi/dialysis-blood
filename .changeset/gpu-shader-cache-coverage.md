---
"dialysis": patch
---

Complete GPU shader cache coverage behind the existing opt-in `--gpu-shaders` gate on every platform: Chromium/Electron GPU leaves (`GPUCache`, `GrShaderCache`, `GraphiteDawnCache`, `DawnGraphiteCache`, `DawnWebGPUCache`, `ShaderCache`) across app dirs, browser profiles and Electron apps; Linux Mesa/RADV/NVIDIA (`~/.cache/mesa_shader_cache*`, `~/.cache/radv_builtin_shaders*`, `~/.nv/GLCache`, `~/.cache/nvidia/GLCache`) plus Steam/Lutris shaders; Windows D3DSCache, NVIDIA DXCache/GLCache, AMD/Intel caches and Chromium/Electron leaves; macOS Metal compiler caches and Chromium/Electron leaves. The Windows DirectX shader caches move out of the default-on `cache.windows` category into the opt-in `gpu_shaders` category.
