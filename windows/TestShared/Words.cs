namespace Nexo
{
    /// <summary>The tests read English: Words.T without its lists and settings (Nexo/Words.cs).</summary>
    public static class Words
    {
        public static string T(string english, params object?[] with)
        {
            for (int i = 0; i < with.Length; i++) english = english.Replace("{" + i + "}", with[i]?.ToString());
            return english;
        }
    }
}
