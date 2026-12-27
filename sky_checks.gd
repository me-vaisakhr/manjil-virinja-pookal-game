extends RefCounted

# No clock skip should drop a passenger, reset a route or interrupt a ride.
static func run(g):
 var motor=preload("res://powertrain.gd").new()
 var stored=motor.charge
 for i in 400:motor.update(.25,0.,0.,true,false)
 var idle_charge=motor.charge
 motor.lamps=true
 motor.update(.25,0.,0.,true,false)
 g.check(idle_charge==stored and motor.charge<stored,"parked jeep preserves its battery while manually powered lights draw current")
 var sky=g.atmosphere
 var lamp=sky.lamps
 var before=[g.day,g.mins,g.mode,g.left,g.notice,g.darkening,sky.rate,sky.wind_offset,g.motor.charge]
 var manual=lamp.manual.duplicate(true)
 lamp.manual.clear()
 g.mins=725.
 g.update_sky()
 var high=g.sun.light_energy
 g.check(sky.sun_axis.y>.95 and high>1. and sky.star_gain<.01 and g.env.sky.sky_material==sky.sky_material,"midday sun illuminates the village and stars fade")
 var morning=sky.bearing(-PI*.47,.399)
 var evening=sky.bearing(PI*.47,.399)
 g.check(morning.x>.91 and evening.x<-.91,"summer sun crosses from east to west")
 g.mins=1120.
 g.update_sky()
 g.check(g.darkening>.3 and lamp.auto_on and g.sun.light_energy<high,"lamps come on before the last light at dusk")
 g.day=1
 g.mins=1439.996
 g.update_sky()
 var moon=sky.moon_axis
 var dry=g.weather_amount
 var was=g.actor.position
 var ride=g.mode
 var saved_jobs=g.jobs.duplicate(true)
 sky.rate=0
 sky.advance(g,.05)
 g.update_sky()
 g.check(g.day==2 and g.mins<.1 and g.mode==ride and g.actor.position==was and g.jobs==saved_jobs,"midnight advances the calendar without a forced sleep or teleport")
 g.check(g.env.fog_sky_affect<.10 and sky.sky_material.get_shader_parameter("stars")>.9,"clear night sky stays visible through distant ground haze")
 g.check(sky.moon_axis.dot(moon)>.999 and sky.moon_axis.y>.72 and sky.star_gain>.9 and sky.night>.96 and absf(g.weather_amount-dry)<.005,"moon, stars and weather continue smoothly across midnight")
 var active_cars=[]
 var valid=true
 for car in g.traffic:
  if car.get("borrowed",false) or not car.body.visible:continue
  if car.get("resting",false):
   valid=valid and not car.front.visible and not car.rear.visible
   continue
  active_cars.append(car)
  valid=valid and car.front.visible and car.rear.visible
 g.check(valid and not active_cars.is_empty() and (lamp.coach_front.visible or g.loan.coach) and lamp.spill.size()<=lamp.POOL,"active traffic has bounded road lighting and resting drivers switch both lamp pairs off")
 var car0=g.traffic[0] if active_cars.is_empty() else active_cars[0]
 var stop=car0.get("brake_lit",false)
 car0.brake_lit=false
 g.update_sky()
 var idle=car0.rear.get_meta("level",-1)
 car0.brake_lit=true
 g.update_sky()
 g.check(idle==1 and car0.rear.get_meta("level",-1)==2,"night brake lights brighten independently of tail lamps")
 car0.brake_lit=stop
 g.mode="jeep"
 g.motor.charge=.72
 g.update_sky()
 var active=g.motor.lamps and lamp.jeep_front.visible and g.beams[0].visible
 lamp.toggle(g,false)
 g.update_sky()
 var dark=not g.motor.lamps and not lamp.jeep_front.visible and not g.beams[0].visible
 lamp.toggle(g,true)
 g.check(active and dark and g.motor.lamps and g.beams[0].visible,"driver can override automatic lighting and restore it")
 g.motor.charge=.001
 g.update_sky()
 g.check(not lamp.jeep_front.visible and not g.beams[0].visible,"flat battery cuts both light spill and lenses")
 g.motor.charge=.72
 g.mins=1021.
 g.update_sky()
 g.check(g.raining and g.motor.lamps and lamp.auto_on,"heavy rain enables dipped lamps during the day")
 g.mins=940.
 g.update_sky()
 g.check(not g.raining and not g.motor.lamps and not lamp.auto_on and lamp.spill.is_empty(),"clear daylight releases lamps and active beams")
 for i in 3:sky.cycle_rate(g)
 g.check(sky.rate==0,"time-lapse control cycles back to village speed")
 lamp.manual=manual
 g.day=before[0]
 g.mins=before[1]
 g.mode=before[2]
 sky.rate=before[6]
 sky.wind_offset=before[7]
 g.motor.charge=before[8]
 g.update_sky()
 g.left=before[3]
 g.notice=before[4]
