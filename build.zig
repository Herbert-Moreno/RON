pub fn build(b : *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const RON = b.addModule("RON",
    .{
        .root_source_file = b.path("./src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const is_lib = b.option(bool, "make-library", "make static library") orelse false;

    if (is_lib) {
        const lib = b.addLibrary(.{
            .linkage = .static,
            .name = "RON",
            .root_module = RON,
        });

        b.installArtifact(lib);
    }
    const test_all_step = b.step("test-all", "test all ron tests");

    for (tests) |t| {
        const tst = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path(t.path),
                .target = target,
                .optimize = optimize,
            })
        });
        tst.root_module.addImport("RON", RON);
        b.installArtifact(tst);

        const test_step = b.step(t.name, "test ron");
        var test_exe = b.addRunArtifact(tst);
        test_exe.stdio = .inherit;
        test_step.dependOn(&test_exe.step);
        var test_all_exe = b.addRunArtifact(tst);
        test_all_exe.stdio = .inherit;
        test_all_step.dependOn(&test_all_exe.step);
    }
}

const tests : []TestTable = @constCast(&[_]TestTable{
    .{
        .name = "test-square",
        .path = "tests/square.zig"
    },
    .{
        .name = "test-cube",
        .path = "tests/cube.zig"
    },
    .{
        .name = "test-employees",
        .path = "tests/employees.zig"
    },
    .{
        .name = "test-fromslice",
        .path = "tests/fromslice.zig"
    }
});

const TestTable = struct {
    path : []const u8,
    name : []const u8
};

const std = @import("std");