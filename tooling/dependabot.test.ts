import { expect, test } from "bun:test";
import { Schema } from "effect";
import config from "../.github/dependabot.yml";

const DependabotUpdateSchema = Schema.Struct({
  "package-ecosystem": Schema.String,
  directory: Schema.optional(Schema.String),
  directories: Schema.optional(Schema.Array(Schema.String)),
  schedule: Schema.Struct({
    interval: Schema.String,
  }),
  reviewers: Schema.optional(Schema.Array(Schema.String)),
  assignees: Schema.optional(Schema.Array(Schema.String)),
});

const DependabotConfigSchema = Schema.Struct({
  version: Schema.Literal(2),
  updates: Schema.Array(DependabotUpdateSchema),
});

type DependabotUpdate = Schema.Schema.Type<typeof DependabotUpdateSchema>;

const parsed = Schema.decodeUnknownSync(DependabotConfigSchema)(config);

const coversDirectory = (update: DependabotUpdate, target: string) =>
  update.directory === target ||
  (Array.isArray(update.directories) && update.directories.includes(target));

test("Dependabot runs weekly across Bun, Gradle, and GitHub Actions", () => {
  const bunUpdate = parsed.updates.find(
    (update) => update["package-ecosystem"] === "bun" && coversDirectory(update, "/"),
  );
  const gradleUpdate = parsed.updates.find(
    (update) =>
      update["package-ecosystem"] === "gradle" && coversDirectory(update, "/apps/android/android"),
  );
  const actionsUpdate = parsed.updates.find(
    (update) => update["package-ecosystem"] === "github-actions" && coversDirectory(update, "/"),
  );

  expect(
    bunUpdate?.schedule.interval,
    'Use package-ecosystem "bun" for "/" with weekly updates in .github/dependabot.yml.',
  ).toBe("weekly");
  expect(
    gradleUpdate?.schedule.interval,
    'Use package-ecosystem "gradle" for "/apps/android/android" with weekly updates.',
  ).toBe("weekly");
  expect(
    actionsUpdate?.schedule.interval,
    'Use package-ecosystem "github-actions" for "/" with weekly updates.',
  ).toBe("weekly");

  for (const update of parsed.updates) {
    expect(update.reviewers).toBeUndefined();
    expect(update.assignees).toBeUndefined();
  }
});
