---@meta mw
-- luacheck: ignore
---This file contains definitions and simulations of the MediaWiki enviroment
mw = {}

---Adds a warning which is displayed above the preview when previewing an edit. `text` is parsed as wikitext.
---@param text string
function mw.addWarning(text) end

---Calls tostring() on all arguments, then concatenates them with tabs as separators.
---@param ... any
---@return string
---@nodiscard
function mw.allToString(...) end

---Creates a deep copy of a value. All tables (and their metatables) are reconstructed from scratch. Functions are still shared, however.
---@generic T
---@param value T
---@return T
---@nodiscard
function mw.clone(value) end

---Adds one to the "expensive parser function" count, and throws an exception if it exceeds the limit (see $wgExpensiveParserFunctionLimit).
function mw.incrementExpensiveFunctionCount() end

---Returns true if the current #invoke is being `substed`, false otherwise.
---@return boolean
function mw.isSubsting() end

---See www.mediawiki.org/wiki/Extension:Scribunto/Lua_reference_manual#mw.loadData
---@param module string
---@return table
function mw.loadData(module)
	--TODO: add __index that errors
	return require(module)
end

---This is the same as mw.loadData(), except it loads data from JSON pages rather than Lua tables. The JSON content must be an array or object. See also mw.text.jsonDecode().
---@param page string
---@return table
function mw.loadJsonData(page) end

---Serializes object to a human-readable representation, then returns the resulting string.
---@param object any
---@return string
function mw.dumpObject(object)
	local str = ''
	for k, v in pairs(object) do
		if type(v) == 'table' then
			str = str .. k .. ': ' .. mw.dumpObject(v) .. '\n'
		else
			str = str .. k .. ': ' .. tostring(v) .. '\n'
		end
	end
	return str
end

---Passes the arguments to mw.allToString(), then appends the resulting string to the log buffer.
---@param ... any
function mw.log(...) end

---Calls mw.dumpObject() and appends the resulting string to the log buffer. If prefix is given, it will be added to the log buffer followed by an equals sign before the serialized string is appended (i.e. the logged text will be "prefix = object-string").
---@param object any
---@param prefix any?
function mw.logObject(object, prefix) end

---@class Frame
---@field args table?
mw.frame = {}

---Returns the current frame object, typically the frame object from the most recent #invoke.
---@return Frame
---@nodiscard
function mw.getCurrentFrame()
	return setmetatable(mw.frame, {})
end

---Call a parser function, returning an appropriate string. This is preferable to frame:preprocess, but whenever possible, native Lua functions or Scribunto library functions should be preferred to this interface.
---@param name string
---@param args table|string
---@return string
---@overload fun(self, params: {name: string, args: table|string}): string
---@overload fun(self, name: string, ...: string): string
function mw.frame:callParserFunction(name, args) end

---This is transclusion. As in transclusion, if the passed title does not contain a namespace prefix it will be assumed to be in the Template: namespace.
---@param params {title: string, args: table?}
---@return string
function mw.frame:expandTemplate(params)
	error('Cannot expand template in fake')
end

---This is equivalent to a call to frame:callParserFunction() with function name '#tag:' .. name and with content prepended to args.
---@param name string
---@param content string?
---@param args table|string?
---@return string
---@overload fun(self: Frame, params: {name: string, content: string, args: table|string}): string
function mw.frame:extensionTag(name, content, args) end

---Called on the frame created by {{#invoke:}}, returns the frame for the page that called {{#invoke:}}. Called on that frame, returns nil.
---@return Frame
function mw.frame:getParent() end

---Returns the title associated with the frame as a string. For the frame created by {{#invoke:}}, this is the title of the module invoked.
---@return string
function mw.frame:getTitle() return '' end

---Create a new Frame object that is a child of the current frame, with optional arguments and title.
--This is mainly intended for use in the debug console for testing functions that would normally be called by {{#invoke:}}. The number of frames that may be created at any one time is limited.
---@param params {title: string, args: table}
---@return string
function mw.frame:newChild(params) end

---This expands wikitext in the context of the frame, i.e. templates, parser functions, and parameters such as {{{1}}} are expanded.
---Not recommended. Use frame:expandTemplate or frame:callParserFunction depending on usecase.
---@param params {text: string}
---@return string
---@overload fun(self, text: string): string
function mw.frame:preprocess(params) end

---Gets an object for the specified argument, or nil if the argument is not provided.
---The returned object has one method, object:expand(), that returns the expanded wikitext for the argument.
---@param params {arg: string}
---@return {expand: fun(self):string}
---@overload fun(self, arg: string): {expand: fun(self):string}
function mw.frame:getArgument(params) end

---Returns an object with one method, object:expand(), that returns the result of frame:preprocess( text ).
---@param params {text: string}
---@return {expand: fun(self):string}
---@overload fun(self, text: string): {expand: fun(self):string}
function mw.frame:newParserValue(params) end

---Returns an object with one method, object:expand(), that returns the result of frame:expandTemplate called with the given arguments.
---@param params {title: string, args: table}
---@return {expand: fun(self):string}
function mw.frame:newTemplateParserValue(params) end

mw.hash = {}

---Hashes a string value with the specified algorithm. Valid algorithms may be fetched using mw.hash.listAlgorithms().
---@param algo string
---@param value any
---@return string
function mw.hash.hashValue(algo, value) end

---Returns a list of supported hashing algorithms, for use in mw.hash.hashValue().
---@return string[]
function mw.hash.listAlgorithms() end

---@class Html
---@field private nodes Renderable[]
---@field _build fun(self: Html, ret: string[]) Appends the rendered node to `ret`
mw.html = {}

---Creates a new mw.html object containing a tagName html element. You can also pass an empty string or nil as tagName in order to create an empty mw.html object.
---@param tagName? string
---@param args? {selfClosing: boolean, parent: Html}
---@return Html
function mw.html.create(tagName, args) end

---Appends a child mw.html (builder) node to the current mw.html instance. If a nil parameter is passed, this is a no-op. A (builder) node is a string representation of an html element.
---@param builder? Renderable
---@return self
function mw.html:node(builder) end

---Appends an undetermined number of wikitext strings to the mw.html object. Note that this stops at the first nil item.
---@param ... string|number|nil
---@return self
function mw.html:wikitext(...) end

---Appends a newline to the mw.html object.
---@return self
function mw.html:newline() end

---Appends a new child node with the given tagName to the builder, and returns a mw.html instance representing that new node. The args parameter is identical to that of mw.html.create
---Note that contrarily to other methods such as html:node(), this method doesn't return the current mw.html instance, but the mw.html instance of the newly inserted tag. Make sure to use html:done() to go up to the parent mw.html instance, or html:allDone() if you have nested tags on several levels.
---@param tagName string
---@param args? {selfClosing: boolean, parent: Html}
---@return Html
function mw.html:tag(tagName, args) end

---Set an HTML attribute with the given name and value on the node. Alternatively a table holding name->value pairs of attributes to set can be passed. In the first form, a value of nil causes any attribute with the given name to be unset if it was previously set.
---@param name string
---@param value string|number|nil
---@return self
---@overload fun(self, param: {[string]: string|number|nil})
function mw.html:attr(name, value) end

---Get the value of a html attribute previously set using html:attr() with the given name.
---@param name string
---@return string
function mw.html:getAttr(name) end

---Adds a class name to the node's class attribute. If a nil parameter is passed, this is a no-op.
---@param class string?
---@return self
function mw.html:addClass(class) end

---Set a CSS property with the given name and value on the node. Alternatively a table holding name->value pairs of attributes to set can be passed. In the first form, a value of nil causes any attribute with the given name to be unset if it was previously set.
---@param name string
---@param value string|number|nil
---@return self
---@overload fun(self, param: {[string]: string|number|nil})
function mw.html:css(name, value) end

---Add some raw css to the node's style attribute. If a nil parameter is passed, this is a no-op.
---@param css string?
---@return self
function mw.html:cssText(css) end

---Returns the parent node under which the current node was created.
---@return Html
function mw.html:done() end

---Like html:done(), but traverses all the way to the root node of the tree and returns it.
---@return Html
function mw.html:allDone() end

--- Include the full functionality for faking
mw.html = require('3rd.mw.html')

---@class Language
mw.language = {}

---The full name of the language for the given language code: native name (language autonym) by default, name translated in target language if a value is given for inLanguage.
---@param code string
---@param inLanguage? string
---@return string
function mw.language.fetchLanguageName(code, inLanguage) end

---Fetch the list of languages known to MediaWiki, returning a table mapping language code to language name.
---@param inLanguage? string
---@param include? 'all'|'mwfile'|'mw'
---@return table
function mw.language.fetchLanguageNames(inLanguage, include) end

---Returns a new language object for the wiki's default content language.
---@return Language
function mw.language.getContentLanguage()
	return setmetatable(mw.language, {})
end

mw.getContentLanguage = mw.language.getContentLanguage

---Returns a list of MediaWiki's fallback language codes for the specified code.
---@param code string
---@return string[]
function mw.language.getFallbacksFor(code) end

---Returns true if a language code is known to MediaWiki.
---@param code string
---@return boolean
function mw.language.isKnownLanguageTag(code) end

---Checks whether any localisation is available for that language code in MediaWiki.
---@param code string
---@return boolean
function mw.language.isSupportedLanguage(code) end

---Returns true if a language code is of a valid form for the purposes of internal customisation of MediaWiki.
---@param code string
---@return boolean
function mw.language.isValidBuiltInCode(code) end

---Returns true if a language code string is of a valid form, whether or not it exists. This includes codes which are used solely for customisation via the MediaWiki namespace.
---@param code string
---@return boolean
function mw.language.isValidCode(code) end

---Creates a new language object. Language objects do not have any publicly accessible properties, but they do have several methods, which are documented below.
---@param code string
---@return Language
function mw.language.new(code)
	return mw.language.getContentLanguage()
end

mw.getLanguage = mw.language.new

---Returns the language code for this language object.
---@return string
function mw.language:getCode() end

---Returns a list of MediaWiki's fallback language codes for this language object. Equivalent to mw.language.getFallbacksFor( lang:getCode() ).
---@return string[]
function mw.language:getFallbackLanguages() end

---Returns true if the language is written right-to-left, false if it is written left-to-right.
---@return boolean
function mw.language:isRTL() end

---Converts the string to lowercase, honoring any special rules for the given language.
---@param str string
---@return string
function mw.language:lc(str) end

---Converts the first character of the string to lowercase.
---@param str string
---@return string
function mw.language:lcfirst(str) end

---Converts the string to uppercase, honoring any special rules for the given language.
---@param str string
---@return string
function mw.language:uc(str) end

---Converts the first character of the string to uppercase.
---@param str string
---@return string
function mw.language:ucfirst(str)
	-- TODO: UTF8 support in fake
	if str == 'übung' then
		return 'Übung'
	end
	return (str:gsub("^%l", string.upper))
end

---Converts the string to a representation appropriate for case-insensitive comparison. Note that the result may not make any sense when displayed.
---@param str string
---@return string
function mw.language:caseFold(str) end

---Formats a number with grouping and decimal separators appropriate for the given language. Given 123456.78, this may produce "123,456.78", "123.456,78", or even something like "١٢٣٬٤٥٦٫٧٨" depending on the language and wiki configuration.
---@param num number
---@param options? {noCommafy: boolean}
---@return string
function mw.language:formatNum(num, options)
	local k
	local formatted = tostring(num)
	while true do
		formatted, k = string.gsub(formatted, '^(-?%d+)(%d%d%d)', '%1,%2')
		if (k == 0) then
			break
		end
	end
	return formatted
end

---Formats a date according to the given format string. If timestamp is omitted, the default is the current time. The value for local must be a boolean or nil; if true, the time is formatted in the wiki's local time rather than in UTC.
---@param format string
---@param timestamp string|osdateparam?
---@param localTime boolean?
---@return string
function mw.language:formatDate(format, timestamp, localTime)
	local ostimeWrapper = function(date)
		local time = os.time(date)
		-- Fix for running on MacOS. Year = 0000 returns nil on mac, let's assume it's 0000-01-01
		if time == nil then
			return -62167219200
		end
		return time
	end
	-- Known issue: on Windows, os.date returns nil for timestamps before 1970-01-01, so any date before that
	-- (e.g. DateExt.defaultDate) errors here when running the tests locally on Windows. CI runs on Linux.
	local function localTimezoneOffset(ts)
		local utcDt = os.date("!*t", ts)
		local localDt = os.date("*t", ts)
		localDt.isdst = false
		return os.difftime(ostimeWrapper(localDt --[[@as osdateparam]]), ostimeWrapper(utcDt --[[@as osdateparam]]))
	end

	local function parseDateString(timeString)
		local year, month, day = timeString:match('(%d%d%d%d)-?(%d%d)-?(%d%d)')
		local hour = timeString:match('%d%d%d%d%-?%d%d%-?%d%d[ T]?(%d%d)')
		local minute = timeString:match('%d%d%d%d%-?%d%d%-?%d%d[ T]?%d%d:?(%d%d)')
		local second = timeString:match('%d%d%d%d%-?%d%d%-?%d%d[ T]?%d%d:?%d%d:?(%d%d)')

		return year, month, day, hour, minute, second
	end

	local function makeOsdateParam(year, month, day, hour, minute, second)
		return { year = year, month = month or 1, day = day or 1, hour = hour or 0, min = minute, sec = second }
	end

	local MONTH_NAMES = {'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',
		'October', 'November', 'December'}
	local DAY_NAMES = {'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'}

	-- Parses dates led by a month name, e.g. `Jun 1, 2024 - 12:00` or `June 1 12:00` (year defaults to the current one)
	local function parseMonthNameDateString(timeString)
		local monthName, day, rest = timeString:match('^%s*(%a+)%.?%s+(%d%d?),?(.*)$')
		if not monthName then
			return
		end
		local month
		for index, name in ipairs(MONTH_NAMES) do
			if name:sub(1, 3):lower() == monthName:sub(1, 3):lower() then
				month = index
			end
		end
		if not month then
			return
		end
		rest = rest:gsub('[%-%+]%d?%d:%d%d%s*$', '')
		local year = rest:match('^%s*(%d%d%d%d)') or os.date('!%Y')
		local hour, minute = rest:match('(%d%d?):(%d%d)')
		return year, month, day, hour, minute, nil
	end

	-- Converts the timestamp argument to seconds since epoch, reading dates without an offset as UTC
	local function toUtcSeconds(input)
		if not input then
			return os.time()
		elseif type(input) ~= 'string' then
			-- os.time reads date tables as local time, shift them so they are read as UTC instead
			local ts = ostimeWrapper(input)
			return ts + localTimezoneOffset(ts)
		elseif string.sub(input, 1, 1) == '@' then
			return tonumber(string.sub(input, 2))
		end
		local year, month, day, hour, minute, second = parseDateString(input)
		if not year then
			year, month, day, hour, minute, second = parseMonthNameDateString(input)
		end
		if not year then
			return
		end
		local offset = 0
		local tzSign, tzHour, tzMinutes = input:match('([%-%+])(%d?%d):(%d%d)$')
		if tzSign then
			offset = (tzSign == '-' and -1 or 1) * (tonumber(tzHour) * 3600 + tonumber(tzMinutes) * 60)
		end
		local ts = ostimeWrapper(makeOsdateParam(year, month, day, hour, minute, second))
		return ts + localTimezoneOffset(ts) - offset
	end

	-- Subset of the PHP date format characters, see https://www.php.net/manual/en/datetime.format.php
	local FORMAT_CHARACTERS = {
		d = function(dt) return string.format('%02d', dt.day) end,
		j = function(dt) return tostring(dt.day) end,
		D = function(dt) return DAY_NAMES[dt.wday]:sub(1, 3) end,
		l = function(dt) return DAY_NAMES[dt.wday] end,
		m = function(dt) return string.format('%02d', dt.month) end,
		n = function(dt) return tostring(dt.month) end,
		M = function(dt) return MONTH_NAMES[dt.month]:sub(1, 3) end,
		F = function(dt) return MONTH_NAMES[dt.month] end,
		Y = function(dt) return tostring(dt.year) end,
		y = function(dt) return string.format('%02d', dt.year % 100) end,
		H = function(dt) return string.format('%02d', dt.hour) end,
		G = function(dt) return tostring(dt.hour) end,
		h = function(dt) return string.format('%02d', (dt.hour - 1) % 12 + 1) end,
		g = function(dt) return tostring((dt.hour - 1) % 12 + 1) end,
		i = function(dt) return string.format('%02d', dt.min) end,
		s = function(dt) return string.format('%02d', dt.sec) end,
		a = function(dt) return dt.hour < 12 and 'am' or 'pm' end,
		A = function(dt) return dt.hour < 12 and 'AM' or 'PM' end,
		-- output is always in UTC
		P = function() return '+00:00' end,
		c = function(dt)
			return string.format('%04d-%02d-%02dT%02d:%02d:%02d+00:00', dt.year, dt.month, dt.day, dt.hour, dt.min, dt.sec)
		end,
	}

	local function formatUtc(formatString, seconds)
		local dt = os.date('!*t', seconds)
		local parts = {}
		local index = 1
		while index <= #formatString do
			local char = formatString:sub(index, index)
			if char == '\\' then
				index = index + 1
				table.insert(parts, formatString:sub(index, index))
			elseif char == '"' then
				local closing = formatString:find('"', index + 1, true) or (#formatString + 1)
				table.insert(parts, formatString:sub(index + 1, closing - 1))
				index = closing
			elseif FORMAT_CHARACTERS[char] then
				table.insert(parts, FORMAT_CHARACTERS[char](dt))
			else
				table.insert(parts, char)
			end
			index = index + 1
		end
		return table.concat(parts)
	end

	if format == 'U' then
		local seconds = toUtcSeconds(timestamp)
		return seconds and tostring(seconds) or ''
	end

	local seconds = toUtcSeconds(timestamp)
	if not seconds then
		return ''
	end
	return formatUtc(format, seconds)
end

---Breaks a duration in seconds into more human-readable units, e.g. 12345 to 3 hours, 25 minutes and 45 seconds, returning the result as a string.
---@param seconds number
---@param chosenIntervals table
---@return string
function mw.language:formatDuration(seconds, chosenIntervals) end

---This takes a number as formatted by lang:formatNum() and returns the actual number. In other words, this is basically a language-aware version of tonumber().
---@param str string
---@return number
---@overload fun(str: string?): nil
function mw.language:parseFormattedNumber(str) end

---This chooses the appropriate grammatical form from forms (which must be a sequence table) or ... based on the number n.
---@param n number
---@param ... string
---@return string
---@overload fun(n: number, forms: table):string
function mw.language:convertPlural(n, ...) end

mw.language.plural = mw.language.convertPlural

---This chooses the appropriate inflected form of word for the given inflection code case.
---@param word string
---@param case string
---@return string
function mw.language:convertGrammar(word, case) end

---This chooses the appropriate inflected form of word for the given inflection code case.
---@param case string
---@param word string
---@return string
function mw.language:grammar(case, word) end

---Returns a Unicode arrow character corresponding to direction:
---@param direction 'forwards'|'backwards'|'left'|'right'|'up'|'down'
---@return '→'|'←'|'↑'|'↓'
function mw.language:getArrow(direction) end

---Returns "ltr" or "rtl", depending on the directionality of the language.
---@return 'ltr'|'rtl'
function mw.language:getDir() end

---@class Message
mw.message = {}

---Creates a new message object for the given message key. The remaining parameters are passed to the new object's params() method.
---@param key string
---@param ... any
---@return Message
function mw.message.new(key, ...) end

---Creates a new message object for the given messages (the first one that exists will be used).
---@param ... string
---@return Message
function mw.message.newFallbackSequence(...) end

---Creates a new message object, using the given text directly rather than looking up an internationalized message.
---@param msg string
---@param ... string
---@return Message
function mw.message.newRawMessage(msg, ...) end

---Wraps the value so that it will not be parsed as wikitext by msg:parse().
---@param value string
---@return string
function mw.message.rawParam(value) end

---Wraps the value so that it will automatically be formatted as by lang:formatNum(). Note this does not depend on the Language library actually being available.
---@param value string
---@return string
function mw.message.numParam(value) end

---Returns a Language object for the default language.
---@return Language
function mw.message.getDefaultLanguage() end

---Add parameters to the message, which may be passed as individual arguments or as a sequence table. Parameters must be numbers, strings, or the special values returned by mw.message.numParam() or mw.message.rawParam(). If a sequence table is used, parameters must be directly present in the table; references using the __index metamethod will not work.
---@param ... string|number
---@return self
---@overload fun(self, params: table):self
---@overload fun(self, param: string|number):self
function mw.message:params(...) end

---Like :params(), but has the effect of passing all the parameters through mw.message.rawParam() first.
---@param ... string
---@return self
---@overload fun(self, params: table):self
function mw.message:rawParams(...) end

---Like :params(), but has the effect of passing all the parameters through mw.message.numParam() first.
---@param ... number
---@return self
---@overload fun(self, params: table):self
function mw.message:numParams(...) end

---Specifies the language to use when processing the message. lang may be a string or a table with a getCode() method (i.e. a Language object).
---@param lang string
---@return self
function mw.message:inLanguage(lang) end

---Specifies whether to look up messages in the MediaWiki: namespace (i.e. look in the database), or just use the default messages distributed with MediaWiki.
---@param bool boolean
---@return self
function mw.message:useDatabase(bool) end

---Substitutes the parameters and returns the message wikitext as-is. Template calls and parser functions are intact.
---@return string
function mw.message:plain() end

---Returns a boolean indicating whether the message key exists.
---@return boolean
function mw.message:exists() end

---Returns a boolean indicating whether the message key has content. Returns true if the message key does not exist or the message is the empty string.
---@return boolean
function mw.message:isBlank() end

---Returns a boolean indicating whether the message key is disabled. Returns true if the message key does not exist or if the message is the empty string or the string "-".
---@return boolean
function mw.message:isDisabled() end

---@alias namespaceInfo {id: integer, name: string, canonicalName: string, displayName: string, hasSubpages: boolean, hasGenderDistinction: boolean, isCapitalized: boolean, isContent: boolean, isIncludable: boolean, isMovable:boolean, isSubject: boolean, isTalk: boolean, defaultContentModel: string, aliases: string[], subject: namespaceInfo, talk: namespaceInfo, associated: namespaceInfo}
---@class Site
---@field currentVersion string
---@field scriptPath string
---@field server string
---@field siteName string
---@field namespaces table<integer, namespaceInfo>
---@field contentNamespaces table<integer, namespaceInfo>
---@field subjectNamespaces table<integer, namespaceInfo>
---@field talkNamespaces table<integer, namespaceInfo>
---@field stats SiteStats
mw.site = { server = 'https://liquipedia.net/wiki/' }

---@class SiteStats
---@field pages integer
---@field articles integer
---@field files integer
---@field edits integer
---@field users integer
---@field activeUsers integer
---@field admins integer
mw.site.stats = {}

---Gets statistics about the category. Each new category queried will increment the expensive function count.
---@param category string
---@param which 'all'|'subcats'|'files'|'pages'
---@return integer
---@overload fun(category: string, which: '*'): {all: integer, subcats: integer, files: integer, pages: integer}
function mw.site.stats.pagesInCategory(category, which) end

---Returns the number of pages in the given namespace.
---@param namespace integer
---@return integer
function mw.site.stats.pagesInNamespace(namespace) end

---Returns the number of users in the given group.
---@param group string
---@return integer
function mw.site.stats.usersInGroup(group) end

---Returns a table holding data about available interwiki prefixes. If filter is the string "local", then only data for local interwiki prefixes is returned. If filter is the string "!local", then only data for non-local prefixes is returned. If no filter is specified, data for all prefixes is returned. A "local" prefix in this context is one that is for the same project.
---@param filter nil|'local'|'!local'
---@return {prefix: string, url: string, isProtocolRelative: boolean, isLocal: boolean, isCurrentWiki: boolean, isTranscludable: boolean, isExtraLanguageLink: boolean, displayText:string, tooltip: string?}
function mw.site.interwikiMap(filter) end

mw.text = {}

---Replaces HTML entities in the string with the corresponding characters.
---@param s string
---@param decodeNamedEntities boolean?
---@return string
function mw.text.decode(s, decodeNamedEntities) end

---Replaces characters in a string with HTML entities. Characters '<', '>', '&', '"', and the non-breaking space are replaced with the appropriate named entities; all others are replaced with numeric entities.
---@param s string
---@param charset string?
---@return string
function mw.text.encode(s, charset) end

---Decodes a JSON string. flags is 0 or a combination (use +) of the flags mw.text.JSON_PRESERVE_KEYS and mw.text.JSON_TRY_FIXING.
---@param s string
---@param flags number?
---@return table
function mw.text.jsonDecode(s, flags)
	return require('3rd.jsonlua.mock_json'):decode(s)
end

---Encode a JSON string. Errors are raised if the passed value cannot be encoded in JSON. flags is 0 or a combination (use +) of the flags mw.text.JSON_PRESERVE_KEYS and mw.text.JSON_PRETTY.
---@param s any
---@param flags number?
---@return string
function mw.text.jsonEncode(s, flags)
	return require('3rd.jsonlua.mock_json'):encode(s)
end

---Removes all MediaWiki strip markers from a string.
---@param s string
---@return string
function mw.text.killMarkers(s)
	return s
end

---Joins a list, prose-style. In other words, it's like table.concat() but with a different separator before the final item.
---@param list table
---@param separator string?
---@param conjunction string?
---@return string
function mw.text.listToText(list, separator, conjunction) end

---Replaces various characters in the string with HTML entities to prevent their interpretation as wikitext.
---@param s string
---@return string
function mw.text.nowiki(s)
	-- TODO: This only covers some
	return (string.gsub(s, '["&\'<=>%[%]{|}]', {
		['"'] = '&#34;',
		['&'] = '&#38;',
		["'"] = '&#39;',
		['<'] = '&#60;',
		['='] = '&#61;',
		['>'] = '&#62;',
		['['] = '&#91;',
		[']'] = '&#93;',
		['{'] = '&#123;',
		['|'] = '&#124;',
		['}'] = '&#125;',
	}))
end

---Splits the string into substrings at boundaries matching the Ustring pattern pattern. If plain is specified and true, pattern will be interpreted as a literal string rather than as a Lua pattern.
---@param s string|number
---@param pattern string?
---@param plain boolean?
---@return string[]
function mw.text.split(s, pattern, plain)
	pattern = pattern or "%s"

	local results = {}
	local start = 1
	local splitStart, splitEnd = string.find(s, pattern, start, plain)

	while splitStart do
		table.insert(results, string.sub(s, start, splitStart - 1))
		start = splitEnd + 1
		splitStart, splitEnd = string.find(s, pattern, start, plain)
	end

	table.insert(results, string.sub(s, start))
	return results
end

---Returns an iterator function that will iterate over the substrings that would be returned by the equivalent call to mw.text.split().
---@param s string
---@param pattern string?
---@param plain boolean?
---@return function
function mw.text.gsplit(s, pattern, plain)
	local parts = mw.text.split(s, pattern, plain)
	local index = 0
	return function()
		index = index + 1
		return parts[index]
	end
end

---Generates an HTML-style tag for name.
---@param name string
---@param attrs table?
---@param content nil|string|boolean
---@return string
---@overload fun(params: {name: string, attrs: table, content: nil|string|boolean})
function mw.text.tag(name, attrs, content) end

---Remove whitespace or other characters from the beginning and end of a string.
---@param s string
---@param charset string?
---@return string
function mw.text.trim(s, charset)
	if not charset then
		return string.match(s, '^()%s*$') and '' or string.match(s, '^%s*(.*%S)')
	end
	-- Only literal characters in the charset, no ranges or classes
	local utf8Character = '.[\128-\191]*'
	local trimmed = {}
	for character in string.gmatch(charset, utf8Character) do
		trimmed[character] = true
	end
	local characters = {}
	for character in string.gmatch(s, utf8Character) do
		table.insert(characters, character)
	end
	local first, last = 1, #characters
	while first <= last and trimmed[characters[first]] do
		first = first + 1
	end
	while last >= first and trimmed[characters[last]] do
		last = last - 1
	end
	return table.concat(characters, '', first, last)
end

---Truncates text to the specified length in code points, adding ellipsis if truncation was performed. If length is positive, the end of the string will be truncated; if negative, the beginning will be removed
---@param text string
---@param length number
---@param ellipsis string?
---@param adjustLength boolean
---@return string
function mw.text.truncate(text, length, ellipsis, adjustLength) end

---Replaces MediaWiki <nowiki> strip markers with the corresponding text. Other types of strip markers are not changed.
---@param s string
---@return string
function mw.text.unstripNoWiki(s) end

---Equivalent to mw.text.killMarkers( mw.text.unstripNoWiki( s ) ).
---@param s string
---@return string
function mw.text.unstrip(s) end

---@class Title
---@field id integer
---@field interwiki string
---@field namespace number
---@field nsText string
---@field subjectNsText string
---@field text string
---@field prefixedText string
---@field fullText string
---@field rootText string
---@field baseText string
---@field subpageText string
---@field canTalk string
---@field fragment string?
---@field exists boolean
---@field file File
---@field fileExists boolean
---@field isContentPage boolean
---@field isExternal boolean
---@field isLocal boolean
---@field isRedirect boolean
---@field isSpecialPage boolean
---@field isSubpage boolean
---@field isTalkPage boolean
---@field contentModel string
---@field basePageTitle Title
---@field rootPageTitle Title
---@field talkPageTitle Title?
---@field subjectPageTitle Title
---@field redirectTarget Title|false
---@field protectionLevels table
---@field cascadingProtection table
mw.title = {
	namespace = 0,
	id = 123,
	nsText = '',
	text = 'FakePage',
	prefixedText = 'FakePage',
	fullText = 'FakePage',
	baseText = 'FakePage',
}

---@class File
---@field exists boolean
---@field width number
---@field height number
---@field pages {width: number, height: number}[]?
---@field size number
---@field mimeType string
---@field length number

---Test for whether two titles are equal. Note that fragments are ignored in the comparison.
---@param a Title
---@param b Title
---@return boolean
function mw.title.equals(a, b) end

---Returns -1, 0, or 1 to indicate whether the title a is less than, equal to, or greater than title b.
---@param a Title
---@param b Title
---@return -1|0|1
function mw.title.compare(a, b) end

---Returns the title object for the current page.
---@return Title
function mw.title.getCurrentTitle()
	return setmetatable(mw.title, {})
end

---Creates a new title object. This function is expensive when called with an ID.
---If the text string does not specify a namespace, namespace (which may be any key found in mw.site.namespaces) will be used.
---If the text is not a valid title, nil is returned.
---@param text string
---@param namespace string|integer?
---@return Title?
---@overload fun(id: number):Title?
function mw.title.new(text, namespace)
	return setmetatable(mw.title, {})
end

---Creates a title object with title title in namespace namespace, optionally with the specified fragment and interwiki prefix. namespace may be any key found in mw.site.namespaces. If the resulting title is not valid, returns nil.
---Note that, unlike mw.title.new(), this method will always apply the specified namespace.
---If the text is not a valid title, nil is returned.
---@param namespace string|integer
---@param title string
---@param fragment string?
---@param interwiki string?
---@return Title?
function mw.title.makeTitle(namespace, title, fragment, interwiki) end

---Whether this title is a subpage of the given title.
---@param title2 Title
---@return boolean
function mw.title:isSubpageOf(title2) end

---Whether this title is in the given namespace.
---@param ns string|number
---@return boolean
function mw.title:inNamespace(ns)
	-- Currently only supports mocking main namespace as all busted tests are written expecting it
	return ns == 0
end

---Whether this title is in any of the given namespaces.
---@param ... string|number
---@return boolean
function mw.title:inNamespaces(...)
	-- Currently only supports mocking main namespace as all busted tests are written expecting it
	for _, ns in ipairs(arg) do
		if ns == 0 then
			return true
		end
	end
	return false
end

---Whether this title's subject namespace is in the given namespace.
---@param ns string|number
---@return boolean
function mw.title:hasSubjectNamespace(ns)
	-- Currently only supports mocking main and talk namespace as all busted tests are written expecting it
	return ns == 0 or ns == 1
end

---The same as mw.title.makeTitle( title.namespace, title.text .. '/' .. text ).
---@param text string
---@return Title
function mw.title:subPageTitle(text) end

---Returns title.text encoded as it would be in a URL.
---@return string
function mw.title:partialUrl() end

---Returns the full URL (with optional query table/string) for this title.
---@param query? table|string
---@param proto? 'http'|'https'|'relative'|'canonical'
---@return string
function mw.title:fullUrl(query, proto) end

---Returns the local URL (with optional query table/string) for this title.
---@param query? table|string
---@return string
function mw.title:localUrl(query) end

---Returns the canonical URL (with optional query table/string) for this title.
---@param query? table|string
---@return string
function mw.title:canonicalUrl(query) end

---Returns the (unparsed) content of the page, or nil if there is no page. The page will be recorded as a transclusion.
---@return string?
function mw.title:getContent() end

---@class ustring
---@field maxPatternLength number The maximum allowed length of a pattern, in bytes.
---@field maxStringLength number The maximum allowed length of a string, in bytes.
mw.ustring = {}

---Returns individual bytes; identical to string.byte().
---@see string.byte
---@param s string|number
---@param i? integer
---@param j? integer
---@return integer ...
function mw.ustring.byte(s, i, j) end

---Returns the byte offset of a character in the string. The default for both l and i is 1. i may be negative, in which case it counts from the end of the string.
---@param s string|number
---@param l? integer
---@param i? integer
---@return integer ...
function mw.ustring.byteoffset(s, l, i) end

---Much like string.char(), except that the integers are Unicode codepoints rather than byte values.
---@see string.char
---@param ... integer
---@return string
function mw.ustring.char(...) end

---Much like string.byte(), except that the return values are codepoints and the offsets are characters rather than bytes.
---@see string.byte
---@param s string|number
---@param i? integer
---@param j? integer
---@return integer ...
function mw.ustring.codepoint(s, i, j) end

---Much like string.find(), except that the pattern is extended as described in Ustring patterns and the init offset is in characters rather than bytes.
---@see string.find
---@param s string|number
---@param pattern string|number
---@param init? integer
---@param plain? boolean
---@return integer|nil start
---@return integer|nil end
---@return any|nil ... captured
function mw.ustring.find(s, pattern, init, plain) end

---Identical to string.format(). Widths and precisions for strings are expressed in bytes, not codepoints.
---@see string.format
---@param format string|number
---@param ... any
---@return string
function mw.ustring.format(format, ...) end

---Returns three values for iterating over the codepoints in the string. i defaults to 1, and j to -1. This is intended for use in the iterator form of for:
---@param s string|number
---@param i? integer
---@param j? integer
---@return string
function mw.ustring.gcodepoint(s, i, j) end

---Much like string.gmatch(), except that the pattern is extended as described in Ustring patterns.
---@see string.gmatch
---@param s string|number
---@param pattern string|number
---@return fun():string, ...
function mw.ustring.gmatch(s, pattern) end

---Much like string.gmatch(), except that the pattern is extended as described in Ustring patterns.
---@see string.gsub
---@param s string|number
---@param pattern string|number
---@param repl string|number|table|function
---@param n? integer
---@return string
---@return integer count
function mw.ustring.gsub(s, pattern, repl, n) end

---Returns true if the string is valid UTF-8, false if not.
---@param s string|number
---@return boolean
function mw.ustring.isutf8(s)
	s = tostring(s)
	local index = 1
	while index <= #s do
		local byte = string.byte(s, index)
		local length = byte < 0x80 and 1 or byte >= 0xC2 and byte <= 0xDF and 2
			or byte >= 0xE0 and byte <= 0xEF and 3 or byte >= 0xF0 and byte <= 0xF4 and 4
		if not length then
			return false
		end
		-- Overlong sequences and surrogates are not rejected
		for continuation = index + 1, index + length - 1 do
			local continuationByte = string.byte(s, continuation)
			if not continuationByte or continuationByte < 0x80 or continuationByte > 0xBF then
				return false
			end
		end
		index = index + length
	end
	return true
end

---Returns the length of the string in codepoints, or nil if the string is not valid UTF-8.
---@see string.len
---@param s string|number
---@return integer
function mw.ustring.len(s) end

---Much like string.lower(), except that all characters with lowercase to uppercase definitions in Unicode are converted.
---@see string.lower
---@param s string|number
---@return string
function mw.ustring.lower(s)
	if s == 'Örban' then
		return 'örban'
	end
	return string.lower(s)
end

---Much like string.match(), except that the pattern is extended as described in Ustring patterns and the init offset is in characters rather than bytes.
---@see string.match
---@param s string|number
---@param pattern string|number
---@param init? integer
---@return any ...
function mw.ustring.match(s, pattern, init) end

---Identical to string.rep().
---@see string.rep
---@param s string|number
---@param n integer
---@return string
function mw.ustring.rep(s, n) end

---Identical to string.sub().
---@see string.sub
---@param s string|number
---@param i integer
---@param j? integer
---@return string
function mw.ustring.sub(s, i, j) end

---Converts the string to Normalization Form C (also known as Normalization Form Canonical Composition). Returns nil if the string is not valid UTF-8.
---@param s string|number
---@return string?
function mw.ustring.toNFC(s) return tostring(s) end

---Converts the string to Normalization Form D (also known as Normalization Form Canonical Decomposition). Returns nil if the string is not valid UTF-8.
---@param s string|number
---@return string?
function mw.ustring.toNFD(s) return tostring(s) end

---Converts the string to Normalization Form KC (also known as Normalization Form Compatibility Composition). Returns nil if the string is not valid UTF-8.
---@param s string|number
---@return string?
function mw.ustring.toNFKC(s) return tostring(s) end

---Converts the string to Normalization Form KD (also known as Normalization Form Compatibility Decomposition). Returns nil if the string is not valid UTF-8.
---@param s string|number
---@return string?
function mw.ustring.toNFKD(s) return tostring(s) end

---Much like string.upper(), except that all characters with uppercase to lowercase definitions in Unicode are converted.
---@see string.upper
---@param s string|number
---@return string
function mw.ustring.upper(s) return string.upper(s) end

---@class URI
---@field protocol string?
---@field user string?
---@field password string?
---@field host string?
---@field port integer?
---@field path string?
---@field query table?
---@field fragment string?
mw.uri = {}

---Creates a new URI object from a string.
---@param str string
---@return URI
function mw.uri.new(str) end

---Returns a URI object for the local URL for a page, with optional query string/table
---@param page string
---@param query string|table?
---@return URI
function mw.uri.localUrl(page, query)
	return setmetatable(
		{
			path = page,
			query = query,
		},
		{
			__index = mw.uri,
			__tostring = function (t)
				if not t.query then
					return t.path
				end
				return t.path .. '?' .. (
					type(t.query) == 'string' and t.query or mw.uri.buildQueryString(t.query)
				)
			end
		}
	)
end

---Returns a URI object for the full URL for a page, with optional query string/table
---@param page string
---@param query string|table?
---@return URI
function mw.uri.fullUrl(page, query)
	return setmetatable(
		{
			protocol = 'https',
			host = 'liquipedia.net',
			path = page,
			query = query,
		},
		{
			__index = mw.uri,
			__tostring = function (t)
				if not t.query then
					return mw.site.server .. t.path
				end
				return mw.site.server .. t.path .. '?' .. (
					type(t.query) == 'string' and t.query or mw.uri.buildQueryString(t.query)
				)
			end
		}
	)
end

---@alias UriEncodeType 'QUERY'|'PATH'|'WIKI'

---Percent-encodes a string with the specified encoding type.
---@param str string
---@param enctype UriEncodeType?
---@return string
function mw.uri.encode(str, enctype) end

---Percent-decodes a string with the specified encoding type.
---@param str string
---@param enctype UriEncodeType?
---@return string
function mw.uri.decode(str, enctype) end

---Encodes a table as a URI query string.
---@param query table<string, string|number|any[]|false>
---@return string
function mw.uri.buildQueryString(query)
	---@param str string|number|boolean
	---@return string
	local function encode(str)
		if type(str) ~= 'string' then
			return tostring(str)
		end
		return (str:gsub('([^%w_.~-])', function (character)
			if character == ' ' then
				return '+'
			end
			return string.format('%%%02X', string.byte(character))
		end))
	end

	local ret = {}

	for k, v in pairs(query) do
		if type(v) ~= 'table' then
			v = {v}
		end
		for _, queryArg in ipairs(v) do
			local argRet = {encode(k)}
			if queryArg then
				table.insert(argRet, encode(queryArg))
			end
			table.insert(ret, table.concat(argRet, '='))
		end
	end

	return table.concat(ret, '&')
end

---Decodes the query string `s` to a table. Optional arguments `i` and `j` may be used to specify
---the substring of `s` to be parsed.
---@param s string
---@param i integer? the position of first character of the substring to be parsed; defaults to 1
---@param j integer? the position of last character of the substring to be parsed; defaults to the length of `s`
---@return table
function mw.uri.parseQueryString(s, i, j) end

---Validates the specified table (or URI object).
---@param arg table|URI
---@return boolean result whether the argument was valid
---@return string? desc explanation of the found problems (if any)
function mw.uri.validate(arg) end

---Parses a string into this URI object.
---@param str string
function mw.uri:parse(str) end

---Creates a copy of this URI object.
---@return URI
function mw.uri:clone() end

---Merges the parameters table into the query table of this URI object.
---@param parameters table
function mw.uri:extend(parameters) end

mw.ext = {}
mw.ext.LiquipediaDB = require('definitions.liquipedia_db')

mw.ext.Dota2Ranking = {}

---@alias Dota2RankingEntry {external_id: string, name: string, rating: number, rank: integer}
---@alias Dota2RankingRecord {date: string, provisional: boolean, entries: Dota2RankingEntry[]}
---@return Dota2RankingRecord[]
function mw.ext.Dota2Ranking.get() end

mw.ext.StreamPage = {}

---@param provider string
---@param streamName string
---@return string
function mw.ext.StreamPage.resolve_stream(provider, streamName)
	return streamName
end

mw.ext.VariablesLua = {}
---@alias wikiVariableKey string|number
---@alias wikiVariableValue string|number|nil

---Fake storage for enviroment simulation
---@private
mw.ext.VariablesLua.variablesStorage = {}

---Stores a wiki-variable and returns the empty string
---@param name wikiVariableKey
---@param value wikiVariableValue
---@return string #always an empty string
function mw.ext.VariablesLua.vardefine(name, value)
	mw.ext.VariablesLua.variablesStorage[name] = value
	return ''
end

---Stores a wiki-variable and returns the stored value
---@param name wikiVariableKey Key of the wiki-variable
---@param value wikiVariableValue Value of the wiki-variable
---@return string
function mw.ext.VariablesLua.vardefineecho(name, value)
	mw.ext.VariablesLua.vardefine(name, value)
	return mw.ext.VariablesLua.var(name)
end

---Gets the stored value of a wiki-variable
---@param name wikiVariableKey Key of the wiki-variable
---@return string
function mw.ext.VariablesLua.var(name)
	return mw.ext.VariablesLua.variablesStorage[name] and tostring(mw.ext.VariablesLua.variablesStorage[name]) or ''
end

---Checks if a wiki-variable is stored
---@param name wikiVariableKey Key of the wiki-variable
---@return boolean
function mw.ext.VariablesLua.varexist(name)
	return mw.ext.VariablesLua.variablesStorage[name] ~= nil
end

mw.ext.CurrencyExchange = {}

---@param amount number
---@param fromCurrency string
---@param toCurrency string
---@param date? string
---@return number
function mw.ext.CurrencyExchange.currencyexchange(amount, fromCurrency, toCurrency, date)
	-- Fake mock number
	return 0.97097276906869
end

mw.ext.TeamLiquidIntegration = {}

---Adds a category to a page
---@param name string
---@param sortName string?
function mw.ext.TeamLiquidIntegration.add_category(name, sortName) end

---Follows page redirects
---@param name string
---@return string
function mw.ext.TeamLiquidIntegration.resolve_redirect(name) return name end

mw.ext.TeamTemplate = {}

---@alias teamTemplateData {
---templatename: string,
---historicaltemplate: string?,
---shortname: string,
---name: string,
---bracketname: string,
---page: string,
---icon: string,
---image: string,
---imagedark: string,
---legacyimage: string,
---legacyimagedark: string,
---}

---@param teamtemplate string
---@param date string|number?
---@return teamTemplateData?
function mw.ext.TeamTemplate.raw(teamtemplate, date) end

---@param teamtemplate string
---@return {[string]: string} ## key is formated as `YYYY-MM-DD`and values are team template names
function mw.ext.TeamTemplate.raw_historical(teamtemplate) end

---@param teamtemplate string
---@return boolean
function mw.ext.TeamTemplate.teamexists(teamtemplate) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.team(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.team2(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teamshort(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.team2short(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teambracket(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teamicon(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teamimage(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teampage(teamtemplate, date) end

---@param teamtemplate string
---@param date string|number?
---@return string
function mw.ext.TeamTemplate.teampart(teamtemplate, date) end

mw.ext.SearchEngineOptimization = {}

---@param desc string
function mw.ext.SearchEngineOptimization.metadesc(desc) end

---@param desc string
function mw.ext.SearchEngineOptimization.metadescl(desc) end

---@param image string
function mw.ext.SearchEngineOptimization.metaimage(image) end

mw.ext.Brackets = {}
---@param bracketType string
---@return table
function mw.ext.Brackets.getCommonsBracketTemplate(bracketType) end

mw.ext.Dota2DB = {}

---@alias dota2VetoEntry {hero: string?, order: number?}
---@alias dota2TeamVeto {bans: dota2VetoEntry[]?, picks: dota2VetoEntry[]?}
---@alias dota2PlayerItem {name: string?, image: string?, image_url: string?}

---@class dota2MatchTeamPlayer
---@field aghanimsScepterBuff 0|1|nil
---@field aghanimsShardBuff 0|1|nil
---@field assists integer?
---@field backpackItems dota2PlayerItem[]?
---@field buildingDamage integer?
---@field damage integer?
---@field deaths integer?
---@field denies integer?
---@field facet string?
---@field goldPerMinute integer?
---@field heroId integer?
---@field heroName string?
---@field id integer?
---@field items dota2PlayerItem[]?
---@field kills integer?
---@field lastHits integer?
---@field level integer?
---@field moonShardBuff 0|1|nil
---@field name string?
---@field neutralItem dota2PlayerItem?
---@field position 1|2|3|4|5|nil
---@field towerDamage integer?
---@field totalGold integer?
---@field wards {observerKills: integer?, observerPlaced: integer?, sentryKills: integer?, sentryPlaced: integer?}?
---@field xpPerMinute integer?

---@class dota2MatchTeam
---@field barracksDestroyed integer?
---@field players dota2MatchTeamPlayer[]
---@field roshanKills integer?
---@field side 'radiant'|'dire'|nil
---@field towersDestroyed integer?

---@class dota2MatchData
---@field heroVeto {team1: dota2TeamVeto[], team2:dota2TeamVeto[]}
---@field length string?
---@field lengthInSeconds integer?
---@field patch string?
---@field startTime string?
---@field team1 dota2MatchTeam
---@field team2 dota2MatchTeam
---@field team1score integer?
---@field team2score integer?
---@field winner 1|2|nil

---@param matchId integer
---@param reversed boolean?
---@return dota2MatchData
function mw.ext.Dota2DB.getBigMatch(matchId, reversed) end

mw.ext.valorantdb = {}

---@class valorantMatchApiPlayerStats
---@field score integer
---@field rounds_played integer
---@field kills integer
---@field deaths integer
---@field assists integer
---@field ability_casts {ability_1: integer, ability_2: integer, grenade_casts: integer, ultimate_casts: integer}
---@field head_shot_percent number
---@field acs number
---@field adr number
---@field kast number
---@field playtime_millis integer

---@class valorantMatchApiPlayer
---@field puuid string
---@field game_name string
---@field tag_line string
---@field team_id 'Blue'|'Red'|'Neutral'
---@field competitive_tier integer
---@field party_id string
---@field is_observer boolean
---@field account_level integer
---@field stats valorantMatchApiPlayerStats
---@field character {riot_id: string, name: string, icon_name: string, localized_names: table<string, string>}
---@field lpdb_player? {page_name: string, publisher_id: string, wiki: string}

---@class valorantMatchApiRoundKill
---@field victim string
---@field time_since_round_start_millis integer
---@field time_since_game_start_millis integer
---@field killer string
---@field finishing_damage table
---@field assistants string[]

---@class valorantMatchApiRoundPlayer
---@field kills valorantMatchApiRoundKill[]
---@field score integer
---@field puuid string
---@field economy {remaining: string, armor: string, spent: integer, loadout_value: integer, weapon: string}
---@field damage {receiver: string, leg_shots: integer, head_shots: integer, body_shots: integer, damage: integer}[]

---@class valorantMatchApiRound
---@field round_num integer
---@field round_result 'Bomb defused'|'Eliminated'|'Bomb detonated'|'Round timer expired'|'Surrendered'
---@field round_result_code 'Defuse'|'Elimination'|'Detonate'|'Surrendered'|'' #empty string is for 'time expired'
---@field round_ceremony 'CeremonyDefault'|'CeremonyTeamAce'|'CeremonyFlawless'|'CeremonyCloser'|
---'CeremonyClutch'|'CeremonyThrifty'|'CeremonyAce'| '';
---@field winning_team 'Blue'|'Red'
---@field winning_team_role 'Attacker'|'Defender'
---@field bomb_planter? string
---@field bomb_defuser? string
---@field plant_round_time integer # 0 is no plant
---@field defuse_round_time integer # 0 is no defuse
---@field plant_site? 'A'|'B'
---@field player_stats valorantMatchApiRoundPlayer[]

---@class valorantMatchApiTeam
---@field team_id 'Blue'|'Red'
---@field won boolean
---@field rounds_played integer
---@field rounds_won integer
---@field num_points integer

---@class valorantMatchData
---@field match_id string
---@field map_id string
---@field game_version string
---@field game_length_millis integer
---@field region string
---@field game_start_millis integer
---@field provisioning_flow_id string
---@field is_completed boolean
---@field queue_id string
---@field is_ranked boolean
---@field season_id string
---@field players valorantMatchApiPlayer[]
---@field teams valorantMatchApiTeam[]
---@field round_results valorantMatchApiRound[]

---@param matchId string
---@return valorantMatchData|{error: string}
function mw.ext.valorantdb.getMatchDetails(matchId) end

return mw
