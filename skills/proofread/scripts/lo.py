"""A headless LibreOffice for the proofreading scripts, driven over UNO.

Run the scripts with the system Python, which has the `uno` module: `/usr/bin/python3 -I script.py ...`.
"""
import os
import subprocess
import time

import uno
from com.sun.star.beans import PropertyValue

__all__ = ["prop", "office", "load"]


def prop(name, value):
    """A `PropertyValue`, for UNO calls that take a tuple of them."""
    p = PropertyValue()
    p.Name = name
    p.Value = value
    return p


class office:
    """Start a headless LibreOffice with its own profile under `scratch`; as a context manager, yield
    `(ctx, desktop)` and stop it on the way out, error or not.

    The profile's user name is set to `author`, which is what tracked changes are attributed to.
    The user's own LibreOffice profile is not touched, and a LibreOffice the user has open keeps running.
    """
    # A class rather than @contextlib.contextmanager: on an error the generator form sets __traceback__ on the
    # exception it re-raises, which a UNO exception refuses, and the real error is lost behind that one.

    def __init__(self, scratch, *, author="Claude", initials="C", port=2099):
        self.scratch, self.author, self.initials, self.port = os.path.abspath(scratch), author, initials, port
        self.soffice = self.desktop = None

    def __enter__(self):
        # soffice gets no handle on our stdout: if it did, a caller piping our output would wait on it after we exit.
        self.soffice = subprocess.Popen(["soffice", "--headless", "--invisible", "--nologo", "--norestore",
                                         f"-env:UserInstallation=file://{self.scratch}/profile",
                                         f"--accept=socket,host=localhost,port={self.port};urp;"],
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            local = uno.getComponentContext()
            resolver = local.ServiceManager.createInstanceWithContext("com.sun.star.bridge.UnoUrlResolver", local)
            url = f"uno:socket,host=localhost,port={self.port};urp;StarOffice.ComponentContext"
            for _ in range(120):
                try:
                    ctx = resolver.resolve(url)
                    break
                except Exception:
                    time.sleep(0.5)
            else:
                raise RuntimeError("LibreOffice did not come up")
            smgr = ctx.ServiceManager
            cp = smgr.createInstanceWithContext("com.sun.star.configuration.ConfigurationProvider", ctx)
            upd = cp.createInstanceWithArguments("com.sun.star.configuration.ConfigurationUpdateAccess",
                                                 (prop("nodepath", "/org.openoffice.UserProfile/Data"),))
            upd.setPropertyValue("givenname", self.author)
            upd.setPropertyValue("sn", "")
            upd.setPropertyValue("initials", self.initials)
            upd.commitChanges()
            self.desktop = smgr.createInstanceWithContext("com.sun.star.frame.Desktop", ctx)
        except BaseException:
            self.__exit__(None, None, None)
            raise
        return ctx, self.desktop

    def __exit__(self, exc_type, exc, tb):
        if self.desktop is not None:
            try:
                self.desktop.terminate()
            except Exception:
                pass
        if self.soffice is not None:
            self.soffice.terminate()
            self.soffice.wait(timeout=60)
        return False


def load(desktop, path):
    """Open a document (`.odt`, `.docx`, ...) hidden, for editing in place."""
    url = uno.systemPathToFileUrl(os.path.abspath(path))
    return desktop.loadComponentFromURL(url, "_blank", 0, (prop("Hidden", True),))
