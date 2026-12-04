import openfl.display.Application as FLApplication;
import openfl.display.Preloader;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;
#else
import lime.app.Application;
import lime.system.System;
#end

#if(cpp && windows)
import external.windows.Utils;
#end

#if(!macro && linux)
@:image('ico/default/SHIT-256x256.png')
class ApplicationIcon extends lime.graphics.Image {}
#end

#if(static_link || ios)
@:cppFileCode("\nextern \"C\" int lime_register_prims ();\n::foreach ndlls::::if(registerStatics)::extern \"C\" int ::nameSafe::_register_prims ();::end::::end::")
#end

class ApplicationMain
{
    #if !macro
    public static function main():Void {
        #if(static_link || ios)
        untyped __cpp__("lime_register_prims ()");
        ::foreach ndlls::::if(registerStatics)::untyped __cpp__("::nameSafe::_register_prims ()");::end::::end::
        #end

		#if(cpp && windows)
		Utils.disableErrorReporting();
		Utils.disableWindowsGhosting();
		Utils.setConsoleOutputToUTF8();
        #end

        @:privateAccess
        System.__registerEntryPoint("::APP_FILE::", create);

        #if !html5
        create(null);
        #end
    }

	public static function create(config:Dynamic):Void {
        #if(linux && cpp)
        hxgamemode.GamemodeClient.request_start();
        #end

        ::if(WIN_ORIENTATION != "auto")::
        System.setHint("ORIENTATIONS", ::if(WIN_ORIENTATION == "portrait")::"Portrait PortraitUpsideDown"::else::"LandscapeLeft LandscapeRight"::end::);
        ::end::

        final appMeta:Map<String, String> = [
            "build" => "::meta.buildNumber::",
            "company" => "::meta.company::",
            "file" => "::APP_FILE::",
			"name" => "::meta.title::",
			"packageName" => "::meta.packageName::",
			"version" => "::meta.version::"
        ];

		final app:FLApplication = new FLApplication(appMeta);

        #if linux
        app.onCreateWindow.add((window:lime.ui.Window) -> window.setIcon(new ApplicationIcon()));
        #end

        ::foreach windows::
		final attributes:lime.ui.WindowAttributes = {
            allowHighDPI: ::allowHighDPI::,
            alwaysOnTop: ::alwaysOnTop::,
            transparent: ::transparent::,
            borderless: ::borderless::,
            element: null,
            frameRate: ::fps::,
            #if !web fullscreen: ::fullscreen::, #end
            height: ::height::,
            hidden: ::hidden::,
            maximized: ::maximized::,
            minimized: ::minimized::,
            parameters: ::parameters::,
            resizable: ::resizable::,
            title: "::title::",
            width: ::width::,
            x: ::x::,
            y: ::y::,
        };

        attributes.context = {
            antialiasing: ::antialiasing::,
            background: ::background::,
            colorDepth: ::colorDepth::,
            depth: ::depthBuffer::,
            hardware: ::hardware::,
            #if html5 preserveDrawingBuffer: true, #end
            stencil: ::stencilBuffer::,
            type: null,
            vsync: ::vsync::
        };

		if(app.window == null && config != null) {
			for(field in Reflect.fields(config)) {
				if(Reflect.hasField(attributes, field))
					Reflect.setField(attributes, field, Reflect.field(config, field));
				else if(Reflect.hasField(attributes.context, field))
					Reflect.setField(attributes.context, field, Reflect.field(config, field));
			}
        }

        app.createWindow(attributes);
        ::end::

		final preloader:Preloader = getPreloader();
        app.preloader.onProgress.add((loaded:Int, total:Int) -> @:privateAccess preloader.update(loaded, total));
        app.preloader.onComplete.add(() -> @:privateAccess preloader.start());
        preloader.onComplete.add(start.bind((cast app.window:openfl.display.Window).stage));

        #if !disable_preloader_assets
        ManifestResources.init(config);

        for(library in ManifestResources.preloadLibraries)
            app.preloader.addLibrary(library);

        for(name in ManifestResources.preloadLibraryNames)
            app.preloader.addLibraryName(name);
        #end

        app.preloader.load();

        #if(sys && !ios && !nodejs)
		System.exit(app.exec());
        #end

        #if(linux && cpp)
        hxgamemode.GamemodeClient.request_end();
        #end
    }

    public static function start(stage:openfl.display.Stage):Void {
        @:privateAccess
        if(stage.__uncaughtErrorEvents.__enabled) {
            try {
                ApplicationMain.getEntryPoint();

                stage.dispatchEvent(new openfl.events.Event(openfl.events.Event.RESIZE, false, false));

                if(stage.window.fullscreen)
                    stage.dispatchEvent(new openfl.events.FullScreenEvent(openfl.events.FullScreenEvent.FULL_SCREEN, false, false, true, true));
            }
            catch (e:Dynamic) {
                #if !display
                stage.__handleError(e);
                #end
            }
        } else {
            ApplicationMain.getEntryPoint();

            stage.dispatchEvent(new openfl.events.Event(openfl.events.Event.RESIZE, false, false));

            if(stage.window.fullscreen)
                stage.dispatchEvent(new openfl.events.FullScreenEvent(openfl.events.FullScreenEvent.FULL_SCREEN, false, false, true, true));
        }
    }

	public static function __init__():Void
		final init:Class<Application> = Application;
    #end

	macro public static function getEntryPoint():Expr {
        var hasMain:Bool = false;

        switch(Context.follow(Context.getType("::APP_MAIN::"))) {
            case TInst(t, params):
				final type:ClassType = t.get();

                for(method in type.statics.get()) {
                    if(method.name != "main") continue;
                    hasMain = true;
                    break;
                }

                if(hasMain)
                    return Context.parse("@:privateAccess ::APP_MAIN::.main()", Context.currentPos());
                else if(type.constructor != null) {
                    return macro {
						var current:openfl.display.DisplayObject = stage.getChildAt(0);

                        if(current == null || !(current is openfl.display.DisplayObjectContainer)) {
                            current = new openfl.display.MovieClip();
                            stage.addChild(current);
                        }

                        new DocumentClass(cast current);
                    };
                } else Context.fatalError("Main class \"::APP_MAIN::\" has neither static main nor constructor", Context.currentPos());

            default: Context.fatalError("Main class \"::APP_MAIN::\" isn't class", Context.currentPos());
        }
        return null;
    }

	macro public static function getPreloader():Expr {
        ::if(PRELOADER_NAME != "")::
		final type:Type = Context.getType("::PRELOADER_NAME::");

        switch(type) {
            case TInst(classType, _):

                var searchTypes = classType.get();

                while(searchTypes != null) {
                    if(searchTypes.pack.length == 2 && searchTypes.pack[0] == "openfl" && searchTypes.pack[1] == "display" && searchTypes.name == "Preloader") {
                        return macro {
                            new ::PRELOADER_NAME::();
                        };
                    }

					searchTypes = searchTypes.superClass != null ? searchTypes.superClass.t.get() : null;
                }

            default:
        }

        return macro {
			new Preloader(new ::PRELOADER_NAME::());
        }
        ::else::
        return macro {
			new Preloader(new DefaultPreloader());
        };
        ::end::
    }
}