using PodcastToYoto.Web.Components;
using PodcastToYoto.Web.Data;

namespace PodcastToYoto.Tests;

public class TrackStateTests
{
    [Theory]
    [InlineData(TrackState.Normal, TrackState.Favourite)]
    [InlineData(TrackState.Favourite, TrackState.Excluded)]
    [InlineData(TrackState.Excluded, TrackState.Normal)]
    public void The_button_cycles_normal_favourite_excluded(TrackState from, TrackState to) =>
        Assert.Equal(to, TrackStateButton.Next(from));
}
