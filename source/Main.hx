import lime.app.Application;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.geom.Matrix;

#if desktop
import openfl.events.KeyboardEvent;
#end

//просто для удобства
typedef Song = {
	var name:String;
	var bpm:Int;
	var lulz:String;
	var offset:Int;
}

//fuckamakaka
class Main extends Sprite
{
	static final songs:Array<Song> = [
		{name: 'brainpowder', bpm: 86, lulz: 'LET THE BASS KICK', offset: 93500},
		{name: 'dabointrak', bpm: 138, lulz: 'Boink boink', offset: 111000},
		{name: 'numa', bpm: 90, lulz: 'Maia hi maia hu', offset: 0},
		{name: 'badpig', bpm: 78, lulz: 'Ne...', offset: 0},
		{name: 'zhmisher', bpm: 86, lulz: '42', offset: 0}
	];

	//думал __pool юзать но гавна поел
	final leftMatrix:Matrix = new Matrix();
	final rightMatrix:Matrix = new Matrix();

	var text:TextField;
	var textFormat:TextFormat;
	var holder:Sprite;
	var leftGrad:Sprite;
	var rightGrad:Sprite;
	var timer:Float = 0;
	var pinpon:Float = 0;
	var beatInterval:Float;
	var beatTime:Float = 0;
	var lastTime:Float = 0;
	var bpm:Int;
	var screenWidth:Int = 0;
	var screenHeight:Int = 0;
	var bgColor:Int;
	var curBeat:Int = 0;

	public function new():Void {
		super();
		addEventListener(Event.ADDED_TO_STAGE, init);
	}

	function init(_):Void {
		removeEventListener(Event.ADDED_TO_STAGE, init);

		stage.frameRate = bound(stage.application.window.displayMode.refreshRate, 60, 360);

		#if desktop
		stage.displayState = FULL_SCREEN;
		stage.addEventListener(KeyboardEvent.KEY_UP, (e:KeyboardEvent) -> if (e.keyCode == openfl.ui.Keyboard.F11) stage.displayState = stage.displayState == FULL_SCREEN ? NORMAL : FULL_SCREEN);
		#end

		stage.scaleMode = NO_SCALE;
		stage.align = TOP_LEFT;

		addChild(leftGrad = new Sprite());
		addChild(rightGrad = new Sprite());

		addChild(holder = new Sprite());

		holder.addChild(text = new TextField());
		text.autoSize = LEFT;

		textFormat = new TextFormat("_sans", Std.int(Math.min(screenWidth, screenHeight) / 18), 0xFFFFFF, true, false, true);
		text.defaultTextFormat = textFormat;
		text.selectable = text.mouseEnabled = false;

		final song:Song = songs[Std.random(songs.length)];
		final channel:openfl.media.SoundChannel = openfl.utils.Assets.getSound('ass:ass/${song.name}.ogg').play(song.offset);
		channel?.addEventListener(Event.SOUND_COMPLETE, (_) -> {
			Lib.getURL(new openfl.net.URLRequest('https://t.me/simonarsoff'), '_blank');
			Application.current.window.close();
		});

		bpm = song.bpm;
		beatInterval = 60 / bpm;

		text.text = song.lulz;

		stage.addEventListener(Event.RESIZE, (_) -> {
			screenWidth = Application.current.window.width;
			screenHeight = Application.current.window.height;

			holder.x = screenWidth * 0.5;
			holder.y = screenHeight * 0.5;

			textFormat.size = Std.int(Math.min(screenWidth, screenHeight) / 18);

			text.setTextFormat(textFormat);
			text.defaultTextFormat = textFormat;

			text.x = -text.width * 0.5;
			text.y = -text.height * 0.5;

			drawAll();
		});

		addEventListener(Event.ENTER_FRAME, (_) -> {
			final now:Float = Lib.getTimer();
			final elapsed:Float = (now - lastTime) * 0.001;
			lastTime = now;

			beatTime += elapsed;

			while (beatTime >= beatInterval) {
				beatTime -= beatInterval;
				curBeat++;

				bgColor = (Std.random(256) << 16) | (Std.random(256) << 8) | Std.random(256);
				text.textColor = 0xFFFFFF - bgColor;
				drawAll();
			}

			pinpon += elapsed * 5;

			holder.scaleX = Math.cos(pinpon);
			holder.y = screenHeight * 0.5 + Math.sin(pinpon * Math.PI) * 50;
		});
	}

	function drawAll():Void {
		graphics.clear();
		graphics.beginFill(bgColor);
		graphics.drawRect(0, 0, screenWidth, screenHeight);
		graphics.endFill();

		final darker:Int = adjustColor(-40);
		final lighter:Int = adjustColor(40);
		final odd:Bool = curBeat & 1 != 0;

		leftGrad.graphics.clear();
		leftMatrix.createGradientBox(screenWidth * 0.5, screenHeight, 0, 0, 0);
		leftGrad.graphics.beginGradientFill(LINEAR, [odd ? lighter : darker, bgColor], [1, 1], [0, 255], leftMatrix);
		leftGrad.graphics.drawRect(0, 0, screenWidth * 0.5, screenHeight);
		leftGrad.graphics.endFill();

		rightGrad.graphics.clear();
		rightMatrix.createGradientBox(screenWidth * 0.5, screenHeight, 0, screenWidth * 0.5, 0);
		rightGrad.graphics.beginGradientFill(LINEAR, [bgColor, odd ? darker : lighter], [1, 1], [0, 255], rightMatrix);
		rightGrad.graphics.drawRect(screenWidth * 0.5, 0, screenWidth * 0.5, screenHeight);
		rightGrad.graphics.endFill();
	}

	inline function adjustColor(amount:Int):Int {
		var r:Int = (bgColor >> 16) & 0xFF;
		var g:Int = (bgColor >> 8) & 0xFF;
		var b:Int = bgColor & 0xFF;

		r = bound(r + amount, 0, 255);
		g = bound(g + amount, 0, 255);
		b = bound(b + amount, 0, 255);

		return (r << 16) | (g << 8) | b;
	}

	inline function bound(v:Int, ?min:Int, ?max:Int):Int {
		final lowBnd:Int = min != null && v < min ? min : v;
		return max != null && lowBnd > max ? max : lowBnd;
	}
}