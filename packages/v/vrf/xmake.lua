package("vrf")
    set_homepage("https://github.com/zzxzzk115/VRI-Framework")
    set_description("VRI-Framework - framegraph, streaming builders, asset loaders and app scaffolding over VRI.")
    set_license("MIT")

    add_urls("https://github.com/zzxzzk115/VRI-Framework/archive/refs/tags/$(version).tar.gz",
             "https://github.com/zzxzzk115/VRI-Framework.git")

    add_versions("v0.1.6", "3388d0a91ad360cb82a3bc593a473ed4478a254cd05c60725aeb448433db3e6f")
    add_versions("v0.1.5", "bd90e88a01686cec712fd944c7bdba95a33cfbe0fd7298e15008d0ac94254133")
    add_versions("v0.1.4", "0910ea9318366e38df06f0b9f8c70ef7dcb075157d5eb7295a37f1676d28fde9")
    add_versions("v0.1.3", "7f872d094ffa2844d3fa3f0c2e3feae339082e50e36fa11821dd188c5f356e07")
    add_versions("v0.1.2", "e85efb3a114c747f5cef4e9b134ff19ebc516f46488a570e93cd8487cb63cf5c")
    add_versions("v0.1.1", "a0c03a78ce21c1b628c58f577fac6b0496179a64ade4a704457f32af93cfcf42")
    add_versions("v0.1.0", "d4591f0a325bb2fab5815033d7c1bdcb688cf2bdf6b42d9b98d6dc6cfec30520")

    -- Keep BC7 baking opt-in for package consumers. Before v0.1.2 it requires
    -- libktx; v0.1.2 encodes directly and optionally uses an ISPC host compiler.
    add_configs("imgui",    {description = "Build the Dear ImGui integration", default = true,  type = "boolean"})
    add_configs("sdl3",     {description = "Build the SDL3 window backend",    default = true,  type = "boolean"})
    add_configs("glfw",     {description = "Build the GLFW window backend",    default = false, type = "boolean"})
    add_configs("ktx2",     {description = "Enable the KTX2 texture loader (libktx)", default = false, type = "boolean"})
    add_configs("bake_bc7", {description = "Block-compress cached textures to BC7 on the CPU", default = false, type = "boolean"})
    add_configs("bake_bc7_simd", {description = "Use ISPC SSE2/AVX2 BC7 encoding on x86-64 (v0.1.2+)", default = true, type = "boolean"})
    add_configs("openxr",   {description = "Enable OpenXR support (vrf::xr)",  default = false, type = "boolean"})
    add_configs("vplot",    {description = "Enable the vplot plotting integration", default = false, type = "boolean"})
    add_configs("draco",    {description = "Enable Draco-compressed glTF",     default = false, type = "boolean"})
    add_configs("download", {description = "Enable file download and zip extraction (libcurl, miniz; v0.1.5+)", default = false, type = "boolean"})
    add_configs("tracy",    {description = "Enable Tracy profiler zones",      default = false, type = "boolean"})

    -- Backend selection, forwarded to the vri package (same option set as vri's own).
    add_configs("vulkan", {description = "Enable the Vulkan backend",          default = true,  type = "boolean"})
    add_configs("gl",     {description = "Enable the OpenGL / OpenGL ES backend", default = false, type = "boolean"})
    add_configs("wgpu",   {description = "Enable the WebGPU backend",          default = false, type = "boolean"})
    add_configs("d3d12",  {description = "Enable the Direct3D 12 backend (Windows only)", default = false, type = "boolean"})
    add_configs("metal",  {description = "Enable the native Metal backend (macOS only)",  default = false, type = "boolean"})

    add_deps("fg", "glm")

    on_load(function (package)
        -- Same idiom as the vri package: on_load runs after the consumer's add_requireconfs("**")
        -- resolves, so deps added here must carry the runtime explicitly or they fall back to
        -- CMake's /MD default and fail to link into an /MT consumer (LNK2038).
        local dep_configs = {}
        if package:is_plat("windows") and package:runtimes() then
            dep_configs.runtimes = package:runtimes()
        end

        -- vri and glm appear in vrf's PUBLIC API, so consumers need both. Pinned to the SAME
        -- version VRI-Framework's own external/xmake.lua requires: two vri packages in one
        -- project would link two copies of the C ABI.
        local vri_configs = {
            vulkan = package:config("vulkan"),
            gl     = package:config("gl"),
            wgpu   = package:config("wgpu"),
            d3d12  = package:config("d3d12"),
            metal  = package:config("metal"),
        }
        if dep_configs.runtimes then vri_configs.runtimes = dep_configs.runtimes end
        local vri_version = package:version():ge("0.1.6") and "v0.5.1" or
                            (package:version():ge("0.1.3") and "v0.1.18" or
                            (package:version():ge("0.1.1") and "v0.1.17" or "v0.1.15"))
        package:add("deps", "vri " .. vri_version, {configs = vri_configs})

        -- vshadersystem is confined to shader_library.cpp (PImpl) so its headers stay out of the
        -- public API - but it is a real static lib compiled into vrf.lib, so its symbols (plus
        -- spirv-cross/glslang/xxhash) must resolve in the consumer's final link.
        local shader_version = package:version():ge("0.1.3") and "v1.3.0" or "v1.2.0"
        package:add("deps", "vshadersystem " .. shader_version, {configs = dep_configs})

        if package:config("imgui") then
            package:add("defines", "VRF_WITH_IMGUI")
            local imgui_configs = {sdl3 = package:config("sdl3"), glfw = package:config("glfw")}
            if dep_configs.runtimes then imgui_configs.runtimes = dep_configs.runtimes end
            package:add("deps", "imgui v1.92.5-docking", {configs = imgui_configs})
        end
        if package:config("sdl3") then package:add("deps", "libsdl3", {configs = dep_configs}) end
        if package:config("glfw") then package:add("deps", "glfw",    {configs = dep_configs}) end
        if package:version():ge("0.1.2") then
            package:add("deps", "xxhash", {private = true, configs = dep_configs})
            if package:config("bake_bc7") and package:config("bake_bc7_simd") and
               package:is_arch("x86_64", "x64") and package:is_plat("windows", "linux", "macosx") then
                package:add("deps", "ispc 1.28.2", {host = true, private = true})
            end
        end
        if package:config("ktx2") or (package:config("bake_bc7") and package:version():lt("0.1.2")) then
            local ktx_configs = {ktx1 = true, ktx2 = true, shared = false}
            if dep_configs.runtimes then ktx_configs.runtimes = dep_configs.runtimes end
            package:add("deps", "ktx", {configs = ktx_configs})
        end
        if package:config("draco")  then package:add("deps", "draco", {configs = dep_configs}) end
        if package:config("vplot")  then package:add("deps", "vplot 0.1.1", {configs = dep_configs}) end
        if package:config("vplot") then package:add("defines", "VRF_WITH_VPLOT") end
        if package:config("openxr") then
            package:add("defines", "VRF_WITH_OPENXR")
            -- From v0.1.6 vrf links the OpenXR loader as a shared library on macOS, where
            -- the static loader hides the libc++ exception RTTI from the application.
            local openxr_configs = table.copy(dep_configs)
            if package:version():ge("0.1.6") and package:is_plat("macosx") then
                openxr_configs.shared = true
            end
            package:add("deps", "openxr", {configs = openxr_configs})
            package:add("deps", "vulkan-headers 1.4.335")
        end
        if package:config("download") and package:version():ge("0.1.5") then
            package:add("defines", "VRF_WITH_DOWNLOAD")
            package:add("deps", "libcurl", "miniz", {configs = dep_configs})
        end
        if package:config("tracy") then
            package:add("defines", "VRF_WITH_TRACY", "TRACY_ENABLE")
            package:add("deps", "tracy", {configs = dep_configs})
        end

        -- v0.1.0 did not install the gaussian loader's private archives.
        if package:version():ge("0.1.1") then
            package:add("links", "vrf", "GaussForge", "spz")
            package:add("deps", "zlib", {configs = dep_configs})
        end
    end)

    on_install("windows", "linux", "macosx", function (package)
        local configs = {
            vrf_build_examples = false,
            vrf_build_tests    = false,
            vrf_window_sdl3    = package:config("sdl3"),
            vrf_window_glfw    = package:config("glfw"),
            vrf_with_imgui     = package:config("imgui"),
            vrf_with_openxr    = package:config("openxr"),
            vrf_with_vplot     = package:config("vplot"),
            vrf_with_tracy     = package:config("tracy"),
            vrf_loader_ktx2    = package:config("ktx2"),
            vrf_loader_draco   = package:config("draco"),
            vrf_bake_bc7       = package:config("bake_bc7"),
            vrf_backend_vulkan = package:config("vulkan"),
            vrf_backend_gl     = package:config("gl"),
            vrf_backend_wgpu   = package:config("wgpu"),
            vrf_backend_d3d12  = package:config("d3d12"),
            vrf_backend_metal  = package:config("metal"),
        }
        if package:version():ge("0.1.5") then
            configs.vrf_with_download = package:config("download")
        end
        if package:version():ge("0.1.2") then
            configs.vrf_bake_bc7_simd = package:config("bake_bc7_simd")
        end
        -- The released sources require tinygltf without a version. tinygltf 3 renamed its
        -- headers (tiny_gltf.h -> tiny_gltf_v3.h), so the glTF loader needs the 2.9 series.
        io.replace("external/xmake.lua", 'add_requires("tinygltf")',
                   'add_requires("tinygltf 2.9.x")', {plain = true})
        import("package.tools.xmake").install(package, configs)
    end)

    on_test(function (package)
        -- Compile-only: a link test would need the platform Vulkan loader here.
        assert(package:has_cxxincludes("vrf/vrf.hpp", {configs = {languages = "c++23"}}))
    end)
