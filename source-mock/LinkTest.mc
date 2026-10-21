import Toybox.Lang;
import Toybox.Test;

(:test)
function linksKeepAJbdName(logger as Logger) as Boolean {
    return Links.keeps("JBD-SP16S020-L8S", false);
}

(:test)
function linksKeepFf00WithNoName(logger as Logger) as Boolean {
    return Links.keeps(null, true);
}

(:test)
function linksKeepAJbdNameWithFf00(logger as Logger) as Boolean {
    return Links.keeps("JBD-SP16S020-L8S", true);
}

(:test)
function linksDropNeither(logger as Logger) as Boolean {
    var ok = true;
    if (Links.keeps("Pixel 8", false)) {
        logger.error("kept a name without JBD- or FF00");
        ok = false;
    }
    if (Links.keeps(null, false)) {
        logger.error("kept no name without FF00");
        ok = false;
    }
    return ok;
}

(:test)
function linksDropANameThatOnlyContainsJbd(logger as Logger) as Boolean {
    return !Links.keeps("XJBD-SP16S020", false);
}
