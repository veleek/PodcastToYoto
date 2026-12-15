using PodcastToYoto.Web.Sync;

namespace PodcastToYoto.Tests;

public class NotificationMessageTests
{
    [Theory]
    [InlineData(true, 12, 12, "Created with 12 tracks.")]
    [InlineData(false, 12, 3, "3 new tracks added; 12 tracks in total.")]
    [InlineData(false, 12, 1, "1 new track added; 12 tracks in total.")]
    [InlineData(false, 12, 0, "Updated; 12 tracks in total.")]
    public void Says_only_what_changed(bool created, int tracks, int added, string expected) =>
        Assert.Equal(expected, SyncEngine.NotificationMessage(created, tracks, added));
}
