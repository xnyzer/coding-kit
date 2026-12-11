import { configDefaults, defineConfig } from "vitest/config";

// Two projects: `just test` runs `unit` inside `just check` without any service,
// `just test-integration` runs `integration`, the tests against real services.
export default defineConfig({
  test: {
    projects: [
      {
        test: {
          name: "unit",
          include: ["src/**/*.test.ts"],
          // `exclude` replaces vitest's default list, so the defaults come first.
          exclude: [...configDefaults.exclude, "**/*.integration.test.ts"],
        },
      },
      {
        test: {
          name: "integration",
          include: ["src/**/*.integration.test.ts"],
          // The files share the services, so they run one after another.
          fileParallelism: false,
        },
      },
    ],
  },
});
