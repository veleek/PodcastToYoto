using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace PodcastToYoto.Web.Data.Migrations
{
    /// <inheritdoc />
    public partial class PodcastRotation : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "RotatingCount",
                table: "Subscriptions",
                type: "INTEGER",
                nullable: false,
                defaultValue: 0);

            // "N rotating weekly" (Yoto playlist sources only) becomes no first-N tracks + N rotating.
            migrationBuilder.Sql(
                "UPDATE Subscriptions SET RotatingCount = RecentCount, RecentCount = 0 WHERE Selection = 'RotateWeekly';");

            migrationBuilder.DropColumn(
                name: "Selection",
                table: "Subscriptions");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Selection",
                table: "Subscriptions",
                type: "TEXT",
                nullable: false,
                defaultValue: "First");

            // Only a rotation on its own can be kept; podcast rotations and first N + rotating are lost.
            migrationBuilder.Sql(
                "UPDATE Subscriptions SET Selection = 'RotateWeekly', RecentCount = RotatingCount WHERE Kind = 'YotoPlaylist' AND RotatingCount > 0 AND RecentCount = 0;");

            migrationBuilder.DropColumn(
                name: "RotatingCount",
                table: "Subscriptions");
        }
    }
}
