class_name Cartas
## Los textos de las cartas que conectan los juegos de los grupos (la cadena de la
## espada de Bolívar). Los escribió el equipo: no cambiarlos sin que lo pidan.
##   4. Museo Nacional (reporte de desaparición) -> abre este juego, como flashback.
##   5. Carta interceptada -> Polo se la quita a Elcacas; lleva al juego del Museo del Oro.

## Enlace al juego que sigue la historia (Museo del Oro).
const ENLACE_MUSEO_DEL_ORO: String = "https://nicoc216.github.io/Museo_copia/"

const NACIONAL: Dictionary = {
	"titulo": "Museo Nacional de Colombia",
	"subtitulo": "Reporte de desaparición",
	"fecha": "Bogotá, diciembre de 2026",
	"cuerpo": "Con profundo pesar comunicamos a la nación que la espada del Libertador ha desaparecido de nuestras salas. La magna exposición que reunía las reliquias más sagradas de nuestros museos se ha visto empañada por la audacia de las sombras.\n\nSegún el testimonio estremecido de uno de los guardias que custodiaba el ala principal durante aquella oscura noche, no fue un simple hurto; fue una operación silenciosa y precisa. Entre el eco de los pasos apresurados y el frío de las vitrinas vulneradas, el vigilante alcanzó a distinguir siluetas furtivas desvaneciéndose entre los muros centenarios de la antigua penitenciaría, llevándose consigo el símbolo más alto de nuestra emancipación. La espada ha caído en manos de quienes operan al margen de la ley, y su rastro se pierde en la noche bogotana.",
	"nota": "",
	"enlace": "",
	"boton": "Continuar",
}

const INTERCEPTADA: Dictionary = {
	"titulo": "Carta interceptada tras el atraco",
	"subtitulo": "Escrita por un testigo clave de alta relevancia y arrebatada por los saqueadores",
	"fecha": "Bogotá, diciembre de 2026",
	"cuerpo": "A quien corresponda en las altas esferas de custodia patrimonial:\n\nFui testigo involuntario de la infamia ocurrida en los claustros del Museo Nacional. Vi los rostros ocultos y escuché el susurro de sus planes mientras aseguraban el botín: su ambición no termina en las calles de esta ciudad. Pretenden sacar la espada del Libertador fuera de nuestras fronteras, vender nuestra historia al mejor postor en mercados clandestinos del extranjero.\n\nPero la tierra misma parece reclamar lo que es suyo. Alerto a las autoridades portuarias y aduaneras: la pieza intenta cruzar los filtros de exportación camuflada entre cargamentos ordinarios. Si logran interceptarla a tiempo antes de que abandone el país, no la devuelvan a una vitrina convencional; llévenla donde el brillo ancestral de nuestra tierra la proteja: al Museo del Oro.",
	"nota": "(Nota al margen: Este documento fue hallado en poder de los autores del robo antes de que la inspección aduanera frustrara la fuga de la reliquia).",
	"enlace": ENLACE_MUSEO_DEL_ORO,
	"boton": "Cerrar",
}


## La carta en BBCode, para el bolso (el enlace se puede pulsar ahí también).
static func en_bbcode(carta: Dictionary) -> String:
	var t: String = "[i]%s[/i]\n\n%s\n\n%s" % [carta["subtitulo"], carta["fecha"], carta["cuerpo"]]
	if carta["nota"] != "":
		t += "\n\n[i]%s[/i]" % carta["nota"]
	if carta["enlace"] != "":
		t += "\n\n[b]Continúa la historia aquí:[/b] [url=%s]%s[/url]" % [carta["enlace"], carta["enlace"]]
	return t
