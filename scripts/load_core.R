# Run scripts from the repository root.
for (file in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(file)
