# WebChangeWatcher

WebChangeWatcher is a PowerShell Script









## Stack
ASP.NET Core
C# MAUI HybridWebView
React with TypeScript.
Desktop application runs C# MAUI HybridWebView which runs the React with Typescript.
Vite, TailwindCSS



react
typescript
vite
vitest
tailwindcss


Possible:
eslint
ckeditor5
AG GRid






## Architecture
Follow DDD and FSD at all times.

Desktop and Web versions both point to the API
for logic, but in reality,
the Web App only should mostly be pointing the to the API.

The Desktop Version hosts the Web Version,
the Web Version contacts the API.






