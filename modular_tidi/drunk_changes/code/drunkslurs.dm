/proc/drunk_slur(n)
	var/list/textlist = splittext(strip_html_simple(n), "")
	var/newphrase = ""
	for(var/c in textlist)

		var/ascii = text2ascii(c)
		if(!((ascii >= 65 && ascii <= 90) || (ascii >= 97 && ascii <= 122)))
			newphrase += "[c]"
			continue

		var/newletter = c

		if(prob(10))
			switch(lowertext(c))
				if("o")
					newletter = pick("u", "U")
				if("s")
					newletter = pick("ch", "CH")
				if("a")
					newletter = pick("ah", "AH")
				if("u")
					newletter = pick("oo", "OO")
				if("c")
					newletter = pick("k", "K")

		if(prob(20))
			if(prob(30))
				newletter += "[newletter]"
			else if(prob(10))
				newletter += "[newletter][newletter]"

		switch(rand(1,20))
			if(1 to 3)
				newletter = span_big(newletter)
			if(5 to 8)
				newletter = span_small(newletter)

		if(prob(45))
			newletter = span_bold(newletter)

		newphrase += "[newletter]"

	return newphrase

/proc/new_stutter(n)
	var/te = strip_html_simple(n)
	var/t = ""//placed before the message. Not really sure what it's for.
	n = length_char(te)//length_char of the entire word
	var/p = null
	var/needed = rand(1, 5)
	p = 1//1 is the start of any word
	while(p <= n)//while P, which starts at 1 is less or equal to N which is the length_char.
		var/n_letter = copytext_char(te, p, p + 1)//copies text from a certain distance. In this case, only one letter at a time.
		if(ckey(n_letter) in list("a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z"))
			needed += rand(0,2)
			if(needed > 6)
				n_letter = text("[n_letter]-[n_letter]-[n_letter]")
				needed = 0
			if(needed > 4)
				n_letter = text("[n_letter]-[n_letter]")
				needed = 0
		t = text("[t][n_letter]")//since the above is ran through for each letter, the text just adds up back to the original word.
		p++//for each letter p is increased to find where the next letter will be.
	return copytext_char(t,1,MAX_MESSAGE_LEN)
