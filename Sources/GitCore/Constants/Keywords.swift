enum Keywords {
    static let javaScript = words(
        """
        async await break case catch class const continue debugger default delete do else \
        export extends false finally for from function get if implements import in \
        instanceof interface let new null of private protected public readonly return set \
        static super switch this throw true try type typeof undefined var void while yield \
        as enum declare namespace satisfies keyof
        """
    )

    static let cFamily = words(
        """
        abstract auto bool boolean break byte case catch char class const constexpr continue \
        default delete do double else enum explicit extends extern false final finally float \
        for foreach friend goto if implements import in inline instanceof int interface \
        internal is long namespace new noexcept null nullptr operator out override package \
        private protected public readonly ref return sealed short signed sizeof static \
        struct super switch synchronized template this throw throws true try typedef \
        typename union unsigned using var virtual void volatile when where while async await \
        record include define ifdef ifndef endif
        """
    )

    static let swift = words(
        """
        actor any as associatedtype async await break case catch class continue default \
        defer deinit do else enum extension fallthrough false fileprivate final for func get \
        guard if import in indirect init inout internal is isolated lazy let mutating nil \
        nonisolated open operator override private protocol public repeat rethrows return \
        self Self set some static struct subscript super switch throw throws true try \
        typealias unowned var weak where while
        """
    )

    static let kotlin = words(
        """
        abstract as break by catch class companion const constructor continue data do else \
        enum false final finally for fun if import in init interface internal is lateinit \
        null object open out override package private protected public return sealed super \
        suspend this throw true try typealias val var when where while
        """
    )

    static let go = words(
        """
        break case chan const continue default defer else fallthrough false for func go goto \
        if import interface iota map nil package range return select struct switch true type \
        var string int bool error byte
        """
    )

    static let rust = words(
        """
        as async await break const continue crate dyn else enum extern false fn for if impl \
        in let loop match mod move mut pub ref return self Self static struct super trait \
        true type unsafe use where while str u8 u16 u32 u64 i8 i16 i32 i64 usize isize f32 \
        f64 bool
        """
    )

    static let python = words(
        """
        and as assert async await break class continue def del elif else except False \
        finally for from global if import in is lambda None nonlocal not or pass raise \
        return self True try while with yield match case
        """
    )

    static let ruby = words(
        """
        alias and begin break case class def defined? do else elsif end ensure false for if \
        in module next nil not or redo require rescue retry return self super then true \
        undef unless until when while yield attr_accessor attr_reader private
        """
    )

    static let shell = words(
        """
        case do done echo elif else esac exit export fi for function if in local return set \
        shift source then unset until while readonly
        """
    )

    static let php = words(
        """
        abstract and array as break case catch class clone const continue declare default do \
        echo else elseif extends false final finally fn for foreach function global if \
        implements include instanceof interface namespace new null or private protected \
        public readonly require require_once return static switch throw trait true try use \
        var while yield
        """
    )

    static let sql = words(
        """
        add all alter and as asc between by case check column constraint create cross \
        default delete desc distinct drop else end exists foreign from full group having if \
        in index inner insert into is join key left like limit not null offset on or order \
        outer primary references right select set table then union unique update values view \
        when where with returning
        """
    )

    static let css = words(
        """
        important media import keyframes supports layer container font-face
        """
    )

    private static func words(_ list: String) -> Set<String> {
        Set(list.split(separator: " ").map(String.init))
    }
}
