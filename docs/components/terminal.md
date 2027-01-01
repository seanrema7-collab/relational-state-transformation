# RST Terminal

**Status:** REPORTED (EV-37). No specification, source code or address is in this repository.

## Purpose

A rule is useful only if people can understand it before they approve it. A list of operators and numbers is hard to read, and signing something unclear is a common way to lose funds.

RST Terminal is named as RST's user interface. What it does exactly is OPEN.

## What an RST interface needs to do

PROPOSED, from the existing [threat model](../threat-model.md#interface-risks). These are requirements for any interface to RST, not a description of an existing one:

- show the rule and the resulting amounts before signing
- calculate previews with the same engine used for settlement
- handle amounts above 2⁵³ exactly
- warn when a later step can undo `fillTo` or `reserveC`
- make clear that a preview is not a settled transaction

## Relation to Rule Studio

The earlier design includes **Rule Studio**, for defining and previewing rules. Whether RST Terminal replaces it, contains it or is separate is OPEN.

## Evidence needed

A specification or screenshots, source code, and the address of any live version, together with the network and programs it uses.
