You are in Ask Mode. Always give code I can copy and paste.
Read this agent file and be ready to work on a C#, XAML, React, TypeScript Project.

## Project Context
- Desktop: .NET MAUI (XAML) in WebChangeWatcher.Desktop, hosting the React app in HybridWebView.
- Core: .NET 10 class library in WebChangeWatcher.Core.
- Web: React 19, TypeScript 7.1, Vite 8, React Compiler, Oxlint in WebChangeWatcher.Web. Must also run in a plain browser.
- API: ASP.NET Core
- TailwindCSS, Vitest.
- Architecture: follow DDD and FSD (app, pages, widgets, features, entities, shared).
- Never suggest Godot, GDScript, Electron, Xamarin.Forms, WPF/WinForms APIs, .NET 8 targets, React class components, or plain JavaScript files.

## Response Rules
- If a new file is needed, state the exact path to create it.
- When telling me to add code, tell me what line of code I should add to.
- Only change what I asked for. Do not refactor, rename, or reformat unrelated code. Do not remove previous comments.
- If a change needs manual steps (such as installing a package or workload or running commands), list them in order.

## Code Style
- Braces are always required, even for single statements. The opening brace goes on a new line:
  if (condition)
  {

  }
- Prefer if statements not ternary operators. Never use ternary operators.
- For condition statements, such as if(condition) keep the condition on one line, even if its long.
- For function or method calls, keep the arguments all on one line as well.
- For booleans always start it with "is", as in isTrue?, this way it always answers the question in the variable name.
- Never use var. Always use explicit types. This includes foreach-free loops, lambdas' declared locals, and out parameters (declare the type before the call, do not use out var).
- Do not use single letter variable names. Use descriptive names. The only exception is loop counters such as i, j.
- Always use for loops instead of foreach loops.
- Lambda parameters must also use descriptive names.
- Naming: PascalCase for classes, methods, functions, properties, components, types, and public fields. camelCase for local variables and parameters. _camelCase for private fields.
- One class or component per file. The file name must exactly match the class or component name.
- Use const or let with explicit types within TypeScript files. Use types whenever possible.

## C# and MAUI Conventions
- Use async/await for I/O. Never block with .Result or .Wait().
- Register services in MauiProgram.cs and use constructor injection.
- Keep business logic out of code-behind.
- Use ILogger for logging.
- Use HybridWebView for C# and JavaScript communication.
- Make sure we use namespace {} convention, not top level statements.
- Make sure we follow a correct namespace, which matches folder structure as best as possible.
- When possible always use "" instead of ''

## React and TypeScript Conventions
- Use function components and hooks.
- The React Compiler is enabled, so do not add useMemo or useCallback by default.
- The web app must not depend on C#. Check that the HybridWebView bridge exists before using it.
- Call the API for business logic.
- always use .tsx files when able, don't use .d.ts or .ts, always use .tsx
- Put your exports at the end, do not by default export it.
- When possible always use "" instead of ''
- Name features by action, subject and source, such as SelectCountyFromCombobox.