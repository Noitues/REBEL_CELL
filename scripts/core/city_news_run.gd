class_name CityNewsRun
extends RefCounted
## How far the telling of the city's news is. No picture in it: a view asks what has begun and draws that. The state of the
## game is already the new one before the first news, so nothing here can block or change it.

var news: Array[CityNewsItem] = []
## Seconds since the first news began.
var time: float = 0.0
## A panel lies over the city: the news stand still until it is closed.
var held: bool = false


## Tells `p_news`; with `still` (reduce motion, headless) they have all been told at once.
func _init(p_news: Array[CityNewsItem], still: bool = false) -> void:
	news = p_news
	if still:
		end()


## Lets `delta` seconds pass.
func tick(delta: float) -> void:
	if not held:
		time = minf(time + delta, CityNews.seconds(news))


## Everything has been told, as after any press. The press itself is the view's: on a site or a photo it also acts.
func end() -> void:
	time = CityNews.seconds(news)


## Nothing is left to tell.
func over() -> bool:
	return time >= CityNews.seconds(news)


## Seconds since `item` began; less than 0 = not yet.
func into(item: CityNewsItem) -> float:
	return time - item.at


## How much of `item` has been told, 0 to 1.
func share(item: CityNewsItem) -> float:
	return 1.0 if time >= item.end() else clampf(into(item) / item.seconds, 0.0, 1.0)
