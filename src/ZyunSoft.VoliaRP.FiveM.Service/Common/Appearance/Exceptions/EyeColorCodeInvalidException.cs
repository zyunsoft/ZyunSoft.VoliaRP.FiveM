using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance.Exceptions;

/// <summary>Код кольору очей виходить за підтримуваний діапазон.</summary>
public sealed class EyeColorCodeInvalidException()
	: DomainException(
		"eye_color_code_invalid",
		"EyeColorCodeInvalid",
		"Код кольору очей має бути від 0 до 31.")
{
}
