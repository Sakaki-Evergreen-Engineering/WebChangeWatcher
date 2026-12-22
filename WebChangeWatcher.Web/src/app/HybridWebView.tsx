// HybridWebView.tsx
declare global
{
    interface Window
    {
        HybridWebView?:
        {
            InvokeDotNet: <ResultType>(methodName: string, parameters: unknown[]) => Promise<ResultType>
        }
    }
}

export {}