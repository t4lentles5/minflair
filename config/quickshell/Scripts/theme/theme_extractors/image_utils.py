import hashlib
import os
import subprocess


def prepare_image(image_path):
    processing_path = image_path
    magick_path = image_path

    ext = os.path.splitext(image_path)[1].lower()
    if ext in [".gif", ".webp"]:
        home = os.path.expanduser("~")
        frames_dir = os.path.join(home, ".cache", "quickshell", "frames")
        os.makedirs(frames_dir, exist_ok=True)
        # Wallpapers in different collections can share the same filename.
        base_name = hashlib.sha256(os.fsencode(os.path.abspath(image_path))).hexdigest()
        cached_frame = os.path.join(frames_dir, base_name + ".jpg")

        need_extract = True
        if os.path.exists(cached_frame):
            src_mtime = os.path.getmtime(image_path)
            cache_mtime = os.path.getmtime(cached_frame)
            if cache_mtime >= src_mtime:
                need_extract = False

        if need_extract:
            extracted = False
            # 1. Try GdkPixbuf (extremely fast and lightweight for GIF and WebP, reads only frame 0)
            try:
                import gi

                gi.require_version("GdkPixbuf", "2.0")
                from gi.repository import GdkPixbuf

                pixbuf = GdkPixbuf.Pixbuf.new_from_file(image_path)

                if pixbuf.get_has_alpha():
                    bg = GdkPixbuf.Pixbuf.new(
                        GdkPixbuf.Colorspace.RGB,
                        False,
                        8,
                        pixbuf.get_width(),
                        pixbuf.get_height(),
                    )
                    bg.fill(0x000000FF)
                    pixbuf.composite(
                        bg,
                        0,
                        0,
                        pixbuf.get_width(),
                        pixbuf.get_height(),
                        0,
                        0,
                        1.0,
                        1.0,
                        GdkPixbuf.InterpType.BILINEAR,
                        255,
                    )
                    pixbuf = bg

                pixbuf.savev(cached_frame, "jpeg", ["quality"], ["90"])
                extracted = True
            except Exception as e:
                print("Warning: GdkPixbuf frame extraction failed:", e)

            # 2. Fallback to ffmpeg (fast seek, decodes single frame without memory ballooning)
            if not extracted:
                try:
                    res = subprocess.run(
                        [
                            "ffmpeg",
                            "-y",
                            "-ss",
                            "0",
                            "-i",
                            image_path,
                            "-vframes",
                            "1",
                            cached_frame,
                        ],
                        capture_output=True,
                    )
                    if res.returncode == 0 and os.path.exists(cached_frame):
                        extracted = True
                except Exception as e:
                    print("Warning: ffmpeg frame extraction failed:", e)

        if os.path.exists(cached_frame):
            processing_path = cached_frame
            magick_path = cached_frame
        else:
            print("Warning: no cached frame available, using original file.")

    return processing_path, magick_path
