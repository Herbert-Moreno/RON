pub fn build(b : *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const module = b.createModule(.{
        .root_source_file = b.path("./src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const lib = b.addLibrary(.{
        .linkage = .static,
        .name = "RON",
        .root_module = module,
    });

    b.installArtifact(lib);

    const exe = b.addExecutable(.{
        .name = "RON_TEST",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/squaretest.zig"),
            .target = target,
            .optimize = optimize,
        })
    });
    exe.root_module.addImport("RON", lib.root_module);

    const test_step = b.step("run", "test ron");
    var test_exe = b.addRunArtifact(exe);
    test_step.dependOn(&test_exe.step);
}

const std = @import("std");