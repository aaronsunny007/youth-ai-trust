* Independent counts for the interaction and Delphi data (p9, p10, p11): rebuild turn counts and group summaries.
quietly do stata/00_setup.do
global script "text"
putinit

* evidence-request share of eligible sessions, by task, from the adjudicated reviewer codes only
* (R/13 falls back to the dictionary where no reviewer code exists, so compare on the reviewer-coded subset)
import delimited using "data/interaction/turns.csv", stringcols(_all) clear
destring turn, replace
gen byte user_turn = speaker == "user" & text != ""
gen byte ev = code == "evidence_request" & speaker == "user"
gen byte ch = code == "challenge"
gen byte rv = code == "revision"
bysort session_id: egen last = max(turn)
* challenge -> revision within the next two turns; observable only if a later turn exists
gen byte observable = ch & turn < last
gen byte revised = 0
forvalues k = 1/2 {
    bysort session_id (turn): replace revised = 1 if observable & rv[_n+`k'] == 1 & _n + `k' <= _N
}
quietly count if ch
putres text.challenges `r(N)'
quietly count if observable
putres text.observable `r(N)'
quietly count if revised
putres text.revised `r(N)'
collapse (max) eligible = user_turn ev, by(reader_id session_id task)
keep if eligible
foreach tk in factual creative {
    quietly count if task == "`tk'"
    putres text.sessions.`tk' `r(N)'
    quietly summarize ev if task == "`tk'"
    putres text.ev_share.`tk' `r(mean)'
}

* Delphi: valid ratings, unable-to-judge counts and support by group and round
import delimited using "data/delphi/ratings.csv", stringcols(_all) clear
gen byte utj = rating == "UTJ"
gen r = real(rating)
gen byte valid = inrange(r, 1, 5)
gen byte support = inlist(r, 4, 5) if valid
collapse (sum) n_valid = valid n_utj = utj (mean) support, by(round statement_id group)
export delimited using "$out/delphi_group_summary.csv", replace
