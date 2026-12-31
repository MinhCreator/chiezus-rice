---
tags:
  - flashcards/linux
cssclasses:
  - study-cute
  - study-linux
  - flash-page
---
![[banner flashcards.svg]]

Press **Alt + Q** to play a quiz: type the answer or pick one of four. To add a card, write `question`, two colons, then `answer` on one line.

## 📁 Files and folders

Where am I? Which command shows the folder I am in?::`pwd`

How do I list everything, with hidden files and readable sizes?::`ls -lah`

How do I copy a whole folder?::`cp -r old new`

Which command both moves and renames files?::`mv`

Where do files deleted with `rm` go?::Nowhere. They skip the trash, so be careful.

How do I find every `.md` file under this folder?::`find . -name "*.md"`

How do I extract `file.tar.gz`?::`tar xf file.tar.gz`

## ⌨️ Handy keys

How do I stop a command that is running?::`Ctrl+C`

How do I search the commands I typed before?::`Ctrl+R`

Which key finishes a file name for me?::`Tab`

How do I get short examples for a command?::`tldr command`

## 🔗 Pipes and text

What is the difference between `>` and `>>`?::`>` replaces the file, `>>` adds to the end.

What does the pipe `|` do?::It sends the output of one command into the next one.

How do I search for text inside all files here?::`grep -rn "text" .` or `rg "text"`

How do I count repeated lines in a file?::`sort file | uniq -c`

## 🔒 Permissions and settings

How do I make a script runnable?::`chmod +x script.sh`

What does permission `600` mean?::Only the owner can read and write it. Good for secrets.

What does `755` mean?::The owner can do everything. Others can read and run it.

Which folder holds system settings?::`/etc`

Where do my own app settings usually live?::`~/.config`

## 🩺 Checking the system

How do I see how full my disks are?::`df -h`

How do I see how big each item in this folder is?::`du -sh *`

How do I see how much memory is free?::`free -h`

How do I politely stop a program if I know its PID?::`kill PID`

When should I use `kill -9`?::Only when normal `kill` fails. The program gets no chance to save.
