using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace PodcastToYoto.Web.Data.Migrations
{
    /// <summary>Replaces Episodes.IsFavourite with a State column (Normal / Favourite / Excluded); favourites carry over.</summary>
    public partial class EpisodeTrackState : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "State",
                table: "Episodes",
                type: "TEXT",
                nullable: false,
                defaultValue: "Normal");

            migrationBuilder.Sql("UPDATE Episodes SET State = 'Favourite' WHERE IsFavourite = 1;");

            migrationBuilder.DropColumn(
                name: "IsFavourite",
                table: "Episodes");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Exclusions have no equivalent before this migration and are lost.
            migrationBuilder.AddColumn<bool>(
                name: "IsFavourite",
                table: "Episodes",
                type: "INTEGER",
                nullable: false,
                defaultValue: false);

            migrationBuilder.Sql("UPDATE Episodes SET IsFavourite = 1 WHERE State = 'Favourite';");

            migrationBuilder.DropColumn(
                name: "State",
                table: "Episodes");
        }
    }
}
