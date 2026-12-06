# Godot development instructions

## Working agreement

- Act as a critical development partner. Challenge assumptions and identify risks or conflicts with requirements, existing behavior, or verified engine constraints. Distinguish verified facts, assumptions, recommendations, and open decisions.
- Resolve uncertainty through the project index, relevant source and configuration, and verified environment notes before asking. If a missing decision materially affects correctness, gameplay, architecture, or technical constraints, explain the impact, ask a focused question, and pause the affected work. Present trade-offs and a recommendation when they matter. Approval requires an explicit decision.
- Get approval before changing agreed gameplay, significant architectural boundaries, or major technology choices. Make routine implementation decisions within approved requirements and established conventions. Preserve unresolved requirements as undecided.
- Implement only the requested scope and stage. Preserve unrelated behavior, changes, and established interfaces. Avoid unsolicited refactors, renames, dependencies, and speculative features. Work incrementally and verify the feature through its normal entry points.

## Initialize the foundation

Use this workflow when the developer requests onboarding or asks to begin work with uninitialized documentation. The README marks the starting state as **Uninitialized**. Check for `project.godot`, implementation files, and existing project documentation. A newly generated `project.godot` alone may still be an empty project. An existing project with only some documentation missing needs targeted initialization of the gaps.

### New or empty project

1. Ask the developer for the game concept and goals, intended genre and core gameplay, target platforms, preferred Godot version and scripting language, and relevant technical constraints. Discuss major architectural choices and proposed hardware and performance targets before recording them as approved.
2. Adapt the README and any project-specific instructions to confirmed information. Use the architecture document to record approved decisions separately from implemented systems. Index only directories and entry points that exist. Replace applicable placeholders, record unresolved choices as **Undecided**, and mark verified absences as **None yet** where useful.
3. Treat onboarding as documentation work. Starting gameplay or scaffolding, or selecting major technologies, requires separate approval.

### Existing project

1. Preserve existing project instructions and documentation. Inspect the repository structure, `project.godot`, existing environment notes, and relevant scenes, scripts, Resources, dependencies, and tests. Verify the engine version and edition from available toolchain evidence. Distinguish configured settings and actual runtime verification.
2. Merge the foundation with valid project-specific guidance. Reconcile conflicting implementation descriptions against the source. If code and an approved requirement differ, record the discrepancy and ask about intent when it affects the work. Preserve useful documentation, report gaps, and ask only questions that cannot be resolved from evidence. Keep onboarding free of automatic refactors, migrations, and dependency changes.
3. Update the README with confirmed status and verified workflows. Populate the index from the actual source tree and record verified ownership, dependencies, and lifecycle in architecture. Keep approved future decisions and unresolved issues explicit.

For either path, update the README status to **Initialized** once the applicable documentation is populated and reviewed. Record remaining unknowns where they belong. Resume targeted navigation on subsequent tasks. Repeat the initial audit only when a new need warrants it.

## Repository navigation and documentation

Start with the [project index](docs/project-index.md) to locate source, entry points, configuration, direct dependencies, and validation. Read the relevant [architecture](docs/architecture.md) sections for ownership, interfaces between systems, and lifecycle. Inspect the narrowest relevant source and dependency ranges, then widen the search whenever correctness requires it. Reuse verified findings and skip unrelated tree scans, history, and reports. Source and configuration are authoritative for current implementation. Correct relevant outdated documentation within the same task.

| Document | Responsibility |
| --- | --- |
| [AGENTS.md](AGENTS.md) | Development rules, collaboration, and validation policy |
| [README.md](README.md) | Game overview and status, setup and run instructions, routine workflows, and documentation entry points |
| [Project index](docs/project-index.md) | Where to find systems, public interfaces, configuration, test and diagnostic entry points, and related guides |
| [Architecture](docs/architecture.md) | System boundaries, ownership, dependencies, data flow, lifecycle, and decisions |

When a component changes, update the relevant document in the same task. Update the index for moves or material changes to responsibilities, public interfaces, entry scenes, configuration, direct dependencies, and test or profiling entry points. Update architecture for changes to boundaries, scene composition, ownership, dependencies, data flow, threading, or lifecycle. Update the README when setup, workflows, or player-facing status change. Document important gameplay behavior and detailed contracts in the relevant feature guide when one exists. Add focused guides when the detail warrants them and link them from the index. Keep verified tool versions, commands, and procedures in the README or a linked environment guide. Keep machine-specific paths out of shared documentation.

Describe what exists, and label approved future work and open decisions explicitly. Link to the owning document for detail. Avoid duplicate inventories, historical logs in navigation pages, and rewrites for private implementation details. Verify affected entries, links, and claims against the source before finishing.

## Design and code

### Architecture and scope

- Inspect the feature's normal entry points, callers, and direct dependencies before editing. Follow existing boundaries, file structure, and scene composition. Solve the confirmed problem within the requested stage.
- Give each system a clear responsibility and an explicit owner for its state, resources, and lifecycle. Keep dependencies directional and avoid cycles. Group related scenes, scripts, Resources, and feature-specific assets when that fits the existing project. Keep genuinely shared code independent of its original feature.
- Prefer composition for behavior that needs to be reused independently. Reuse an existing implementation when the semantics match. Introduce a helper, component, base class, or framework only when it removes real complexity or serves a demonstrated need. Avoid placeholder systems, large global managers, temporary workarounds, and speculative extensions.
- Preserve documented behavior, defaults, public interfaces, and compatibility with existing content, configuration, and saves where required. Preserve names and resource identifiers unless a justified change requires otherwise. If an approved change affects a shared contract, update its consumers and account for existing data together.

### Writing code

- Follow the official style guide for the project's language and the repository's naming, formatting, and documentation conventions. Default to clear English for identifiers, comments, and technical documentation when establishing new conventions.
- Use descriptive names for files, classes, scenes, nodes, methods, signals, and variables. Keep methods focused on one responsibility. Prefer straightforward control flow and explicit contracts. Introduce indirection only when it makes responsibilities or behavior clearer.
- Use typed GDScript in GDScript projects. Type parameters, return values, member variables, exported properties, and local variables where explicit types clarify the contract or prevent ambiguity. Keep managed or native interfaces consistent with their own language conventions.
- Name constants whose values carry meaning. Use typed exported properties and Resources for designer-tunable values. Preserve established defaults and document units, valid ranges, or compatibility constraints where callers and designers need them.
- Use comments to explain non-obvious intent, invariants, lifecycle assumptions, or engine constraints. Explain public contracts where callers need them. Remove comments that merely repeat the implementation.
- Validate inputs at public interfaces, configuration boundaries, or other points where data may be invalid. Handle expected failure, missing data, and cleanup with useful diagnostics. For operations that can fail partway, be repeated, or run concurrently, check that state remains consistent and that cleanup or retry is safe.

### C# and .NET projects

These rules apply when the project uses C#, including mixed-language projects. Routine work in an approved C# codebase follows the same scope and review rules as work in any other chosen language.

- Verify and record the .NET-enabled Godot version, required .NET SDK, Godot SDK reference, target frameworks, and any platform-specific export constraints. Read the actual project or solution and applicable settings such as `global.json`, `.editorconfig`, and shared MSBuild properties. Use the project's verified build entry point and configuration. Keep SDK, target-framework, package, nullable, and analyzer policy changes within the approved scope.
- Follow project C# conventions and Microsoft guidance where local conventions are absent. Use standard C# naming and access modifiers, keep public APIs small, and respect the project's nullable reference type policy. Model absence in the types where supported and validate required scene references at the appropriate lifecycle boundary. Resolve affected compiler and analyzer diagnostics without suppressions that merely hide problems.
- Use Godot's C# bindings and version-appropriate source-generation conventions. Where required by the engine version, mark Godot-derived script classes `partial` and keep attached class and file names aligned. Use typed references and `[Export]` for editor-configurable members where supported. Verify supported types at engine boundaries such as exports, signals, and calls between C# and GDScript. Prefer ordinary typed C# interfaces for interactions that stay within C#.
- Prefer typed C# signal events where supported and match subscriptions to the subscriber's lifetime. Verify teardown for longer-lived publishers, custom signals, and capturing lambdas. Account for the lifetime of the underlying Godot object when holding a managed reference or resuming asynchronous work. Call scene and engine APIs only from contexts the project's Godot version documents as safe.

### Godot APIs, scenes, and resources

- Prefer native, officially supported Godot functionality. Inspect the project's actual engine configuration before changing it. Verify unfamiliar APIs, lifecycle behavior, limitations, and compatibility in official documentation for the project's version and edition. Consult matching engine source when documentation is insufficient. Report important limits or claims you could not verify. Avoid deprecated APIs and invented methods, properties, or signals.
- Reuse verified environment notes and procedures. Recheck the relevant finding when a version changes, a related failure occurs, evidence conflicts, or a new requirement calls for verification. Refer to official sources for important technical decisions and limitations.
- Respect the project's chosen scripting language. Justify and obtain approval for adding or migrating to C#, GDExtension, or another technology. Keep cross-language interfaces small and explicit and verify interoperability. Prefer built-in capabilities. Obtain approval before adding third-party plugins, libraries, frameworks, or services and verify compatibility, maintenance cost, licensing, and attribution.
- Keep scene hierarchies purposeful and keep reusable scenes self-contained. Wire dependencies explicitly and prefer typed references where applicable. Use signals for appropriate decoupling and reserve Autoloads for genuinely global responsibilities. Avoid hard-coded paths into another scene's private hierarchy.
- Treat shared Resource definitions and per-instance mutable state according to their ownership and lifetime. Inspect which references are shared before mutating Resources. Verify node and Resource lifetimes, reference validity, signal disconnection, and cleanup across scene transitions or teardown when applicable.
- Identify who may write authoritative state and which data derives from it. Keep gameplay rules independent of UI and rendering where appropriate. Use physics callbacks for physics-dependent behavior and the appropriate update boundary for presentation. For concurrent work, verify Godot's version-specific thread-safety guarantees and define who owns the data, where results are published, how obsolete results are handled, and how work is released at shutdown. Check when results become usable by their consumers.

## Review the change

- Review the final diff against the requested behavior and repository state. Check for scope creep, accidental default changes, unrelated edits, and missing scenes, settings, resource references, or required metadata.
- Trace the changed behavior from its normal entry point through affected callers and dependencies. Verify the common path and relevant boundaries, including empty or invalid input, older data, repeated calls, partial failure, and scene teardown where applicable. Check that the modified system is actually wired into the project.
- Check every affected contract for compatibility, including signals, scene references, configuration, and persisted data. Confirm that state has a clear writer and that errors or retries leave the system in a usable state. Match documentation to the reviewed implementation.
- Investigate failed checks before changing code or tests. Fix confirmed issues within scope. When a failure remains, report what failed, what evidence ties it to the change, and what is unresolved. A passing build or test count alone cannot establish behavior it did not exercise.

## Testing and validation

Choose validation based on the change's scope, risk, and impact. Keep the following kinds of validation independently runnable where practical.

### Routine development

- Run focused checks for the modified feature and any dependencies whose behavior may change. Prefer existing feature-specific suites and add focused regression coverage when it catches a relevant failure that existing checks miss.
- Use Godot parsing, import, scene loading, and runtime checks as appropriate. Build the affected native target for native changes. Validate changed scenes and configuration through their normal launch or load path when relevant.
- Prefer headless Godot functional tests for automation, the docked Game tab for visual and interactive checks, and native viewport captures for rendered evidence. Use desktop computer-use only when necessary to operate editor controls or verify desktop behavior. Run the standalone fullscreen check separately. See the [level validation workflow](docs/procedural-level.md#validation).
- For C# changes, build the affected project or solution with its verified .NET toolchain and inspect compiler, source-generator, and analyzer diagnostics. Ensure Godot loads the updated assembly before testing scenes or scripts that use it, including tests launched from GDScript. Where relevant, verify changed exported members and signals in the editor or scene and exercise affected runtime behavior. If an export target or packaging configuration is affected, validate the applicable export and report the platforms actually checked.
- Exercise relevant edge cases and failure conditions. Use document and link checks for documentation-only changes. Run runtime validation when documentation changes also affect executable behavior or configuration.

### Regression and integration

- Run dependent suites for changes to shared interfaces, data contracts, or foundational systems. Run integration checks when independently owned systems begin interacting or their interaction changes.
- Run the complete applicable functional suite at the end of a formal implementation stage. Run broader regression checks at major integration milestones or when changes have project-wide consequences. Rerun affected checks when later changes invalidate their results.

### Performance, stress, and duration

- Run relevant benchmarks when changing performance-critical systems, investigating regressions, comparing optimization options, or when requested. Reuse established workloads and baselines where applicable and keep benchmark runs independent of functional regression checks.
- Run targeted stress, scalability, or soak checks at relevant integration milestones and when changes to concurrency, scheduling, streaming, or resource lifetimes need sustained-operation evidence. Choose duration and workload for the specific failure modes under investigation.

### Efficiency and integrity

- Keep routine checks fast enough to run frequently. Reuse still-valid results and limit repeat builds, imports, diagnostics, and benchmarks to what the change or a new finding warrants. Preserve needed coverage and obtain approval before adding test dependencies or frameworks.
- Honor explicit developer limits on validation and report the resulting gaps. Check both exit codes and relevant logs or diagnostics. Keep errors, warnings, and meaningful assertions visible. Do not weaken assertions, skip failing tests, or change expected behavior merely to obtain a passing result.
- Report which builds, suites, benchmarks, and manual checks actually ran and their results. Distinguish current evidence from earlier results, and headless checks from interactive or target-platform testing. Report failures, regressions, and behavior that remains unverified.

## Performance

- Establish project-specific target hardware, platforms, workloads, and measurable budgets with the developer. Measure before optimizing. Use representative gameplay for acceptance and label synthetic worst cases as such. Consider frame-time distribution and spikes, memory, CPU, GPU, physics, and other relevant costs.
- Compare baselines under equivalent builds, settings, hardware, and workloads where practical. Record the scenario, measurement method, results, and limitations. Reuse relevant baselines and avoid rerunning unrelated benchmarks. Hardware compatibility claims require verification on the configurations claimed.
- Investigate measured costs before adding complexity. Avoid unnecessary per-frame work, allocation, repeated scene searches, and regeneration in measured hot paths. Preserve correctness and maintainability when optimizing.

## Version control and reporting

- Inspect the working tree and follow repository conventions. Preserve unrelated work, Godot resource identifiers, and required import or UID metadata. Keep generated caches, temporary files, local paths, and secrets out of shared artifacts. Never expose credentials in documentation, logs, or tool output.
- Never use destructive Git operations. Create commits, branches, tags, pushes, or publications only when explicitly authorized. Review staged scope and destination before authorized publication.
- Report the delivered changes and affected systems, material decisions, validation actually performed and its results, relevant limitations, and any remaining manual checks or unresolved issues.
