using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace SMProfile.WebAPI.Models;

[Table("Comeback")]
public class Comeback
{
    [Key]
    public int IdComeback { get; set; }

    [Required, MaxLength(100)]
    public string Titulo { get; set; } = string.Empty;

    [Required]
    public string TitleTrack { get; set; } = string.Empty;

    [Required]
    public DateOnly DataLancamento { get; set; }

    public string? MusicVideo { get; set; }

    public string? Capa { get; set; }

    public ICollection<AlbumFisico> AlbunsFisicos { get; set; } = new List<AlbumFisico>();
}