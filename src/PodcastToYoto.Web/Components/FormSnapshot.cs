using System.Text.Json;

namespace PodcastToYoto.Web.Components;

/// <summary>A form model's values as one string, to tell whether anything changed since it was loaded.</summary>
public static class FormSnapshot
{
    public static string Of<T>(T model) => JsonSerializer.Serialize(model);
}
