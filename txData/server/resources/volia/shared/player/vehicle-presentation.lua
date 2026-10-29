-- Shared wording for menus and roleplay. Native entity classification stays with each side.
local Vehicle = Volia.Vehicle
local function text(label, enter, genitive, accusative, pronoun)
	return {label=label,enter=enter,genitive=genitive,accusative=accusative,pronoun=pronoun or 'його'}
end
local automobile = text('Автомобіль','в автомобіль','автомобіля','автомобіль')
local unknown = text('Транспорт','у транспорт','транспорту','транспорт')
local classes = {
	[8]=text('Мотоцикл','на мотоцикл','мотоцикла','мотоцикл'),
	[9]=text('Позашляховик','у позашляховик','позашляховика','позашляховик'),
	[10]=text('Вантажівка','у вантажівку','вантажівки','вантажівку','її'),
	[11]=text('Службовий транспорт','у службовий транспорт','службового транспорту','службовий транспорт'),
	[12]=text('Фургон','у фургон','фургона','фургон'),
	[13]=text('Велосипед','на велосипед','велосипеда','велосипед'),
	[14]=text('Човен','у човен','човна','човен'),
	[15]=text('Гелікоптер','у гелікоптер','гелікоптера','гелікоптер'),
	[16]=text('Літак','у літак','літака','літак'),
	[17]=unknown,
	[18]=text('Спецтранспорт','у спецтранспорт','спецтранспорту','спецтранспорт'),
	[19]=text('Військовий транспорт','у військовий транспорт','військового транспорту','військовий транспорт'),
	[21]=text('Поїзд','у поїзд','поїзда','поїзд'),
}
classes[20]=classes[10]
local networkTypes = {
	automobile=automobile,
	-- Server network type 'bike' does not distinguish bicycles from motorcycles.
	bike=text('Двоколісний транспорт','на двоколісний транспорт','двоколісного транспорту','двоколісний транспорт'),
	boat=classes[14],heli=classes[15],plane=classes[16],train=classes[21],
	submarine=text('Підводний човен','у підводний човен','підводного човна','підводний човен'),
	trailer=text('Причіп','у причіп','причепа','причіп'),
}
function Vehicle.typeText(class, networkType)
	return classes[class] or networkTypes[networkType]
		or (type(class)=='number' and class%1==0 and class>=0 and class<=22 and automobile) or unknown
end
