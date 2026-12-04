.eqv BOARD_SIDE 12 # actual board dimensions
.eqv VISIBLE_SIDE 10 #visible board dimensions
.eqv BOARD_BYTES 144 # total bytes per board
.eqv CELLS_TO_PLACE 12 # number of starting living cells

.data
# Allocate memory for both boards
board_a: .space BOARD_BYTES
board_b: .space BOARD_BYTES
# store the addresses of the current and next boards
current_board: .word 0
next_board: .word 0

# colony statistics
generation: .word 0 # current generation number
population: .word 0 # current number of living cells
largest_population: .word 0 # highest population reached
generations_completed: .word 0 # Total generations completed
score: .word 0 # Accumulated game score
test_pattern: # Starting coordinates for the 12 test pattern cells
    .asciz "232425323334666768757677"
    generation_text: .asciz "Generation: "
    population_text: .asciz "Population: "
    newline: .asciz "\n"
cell_prefix:	.asciz "Cell "
cell_suffix:	.asciz " of 12\n"
row_prompt:	.asciz "Row (0-9): "
col_prompt:	.asciz "Column (0-9): "
invalid_cell_msg:	.asciz "Invalid or occupied position. Try again.\n"

.text
.globl main

# ---------------------------------------------------------
# main
# Initializes the colony and repeatedly dispatches menu choices.
#
# Arguments:
#     none
#
# Returns:
#     none; exits through a RARS environment call
#
# Modifies:
#     a0, a7, t0
#
# Stack frame:
#     none
# ---------------------------------------------------------
main:
    call reset_colony
    lw a0, current_board
    call display_board
menu_loop:
    
    j exit

# ---------------------------------------------------------
# reset_colony
# Clears both boards, selects board_a as current, selects board_b
# as next, and resets all statistics.
# ---------------------------------------------------------
reset_colony:
    addi sp, sp, -16         # Allocate stack frame
    sw ra, 12(sp)            # Save return address

    la a0, board_a           # Load first board address
    call clear_board         # Clear first board

    la a0, board_b           # Load second board address
    call clear_board         # Clear second board

    la t0, current_board     # Load current pointer address
    la a0, board_a
    sw a0, 0(t0)             # Set board_a as current

    la t0, next_board        # Load next pointer address
    la a0, board_b
    sw a0, 0(t0)             # Set board_b as next

    la t0, generation
    sw zero, 0(t0)           # Reset generation

    la t0, population
    sw zero, 0(t0)           # Reset population

    la t0, largest_population
    sw zero, 0(t0)           # Reset largest population

    la t0, generations_completed
    sw zero, 0(t0)           # Reset completed generations

    la t0, score
    sw zero, 0(t0)           # Reset score

    lw ra, 12(sp)            # Restore return address
    addi sp, sp, 16          # Release stack frame

ret
# ---------------------------------------------------------
# clear_board
# Sets all 144 byte locations in one 12 x 12 board to zero.
# ---------------------------------------------------------
clear_board:
mv t0, a0 #Copy starting board address
li t1, BOARD_BYTES #Initialize remaining byte counter

clear_loop:
  beq t1, zero, clear_done # Exit when all bytes are cleared
  sb zero, 0(t0) # Set current cell to zero
  addi t0, t0, 1 # Move to the next byte 
  addi t1, t1, -1 # Decrease remaining byte counter
  j clear_loop # Repeat the clearing process
  
clear_done:
ret

# ---------------------------------------------------------
# load_test_pattern
# Clears the colony, decodes twelve row-column digit pairs from
# test_pattern, places them on board_a, and initializes population.
# ---------------------------------------------------------
load_test_pattern:

   
# ---------------------------------------------------------
# load_test_pattern
# Clears the colony, decodes twelve row-column digit pairs
# from test_pattern, places living cells on board_a,
# and initializes the population statistics.
#
# Arguments:
#     none
#
# Returns:
#     none
#
# Modifies:
#     a0, a1, a2, t0-t4
#
# Stack frame:
#     12(sp) = saved ra
#      8(sp) = saved s0
#      4(sp) = saved s1
#      0(sp) = saved s2
# ---------------------------------------------------------
load_test_pattern:

#code starts here

    addi sp, sp, -16          # Allocate stack frame
    sw ra, 12(sp)             # Save return address
    sw s0, 8(sp)              # Save s0
    sw s1, 4(sp)              # Save s1
    sw s2, 0(sp)              # Save s2

    call reset_colony         # Clear both boards and reset statistics

    la s0, test_pattern       # Load address of test pattern string
    li s1, CELLS_TO_PLACE     # Number of coordinate pairs remaining
    li s2, 0                  # Number of successfully placed cells

load_pattern_loop:

    beq s1, zero, load_pattern_done  # Stop after all 12 pairs

    lbu a1, 0(s0)             # Load row character
    lbu a2, 1(s0)             # Load column character

    addi a1, a1, -48          # Convert ASCII row to integer
    addi a2, a2, -48          # Convert ASCII column to integer

    lw a0, current_board      # Load current board address
    call place_cell           # Place living cell on the board

    add s2, s2, a0            # Count successful placement
    addi s0, s0, 2            # Move to the next coordinate pair
    addi s1, s1, -1           # Decrease remaining pair count

    j load_pattern_loop       # Repeat until all pairs are processed

load_pattern_done:

    la t0, population         # Load population address
    sw s2, 0(t0)              # Set initial population

    la t0, largest_population # Load largest population address
    sw s2, 0(t0)              # Set initial largest population

    lw s2, 0(sp)              # Restore s2
    lw s1, 4(sp)              # Restore s1
    lw s0, 8(sp)              # Restore s0
    lw ra, 12(sp)             # Restore return address
    addi sp, sp, 16           # Release stack frame

    ret                       # Return to caller





ret

# ---------------------------------------------------------
# create_colony
# Clears the colony and repeatedly requests coordinates until
# exactly twelve distinct valid living cells have been placed.
# ---------------------------------------------------------
create_colony:
addi sp, sp, -16
	sw ra, 12(sp)
	sw s0, 8(sp)
	call reset_colony	# Clear both boards and reset stats
	li s0, 1			# s0 = current cell number (1 to 12)
create_loop:
	li t0, CELLS_TO_PLACE
	bgt s0, t0, create_done	# Stop once 12 cells are placed
	# Print "Cell X of 12\n"
	la a0, cell_prefix
	li a7, 4
	ecall
	
	mv a0, s0
	li a7, 1
	ecall
	
	la a0, cell_suffix
	li a7, 4
	ecall
	
	# Prompt and read Row (0-9)
	la a0, row_prompt
	li a7, 4
	ecall
	
	li a7, 5
	ecall
	mv t0, a0	# Save row before next ecall overwrites a0
	
	# Prompt and read Column (0-9)
	la a0, col_prompt
	li a7, 4
	ecall
	
	li a7, 5
	ecall
	mv t1, a0	# Save column in t1
	
	# Call place_cell(current_board, row, col)
	lw a0, current_board
	mv a1, t0
	mv a2, t1
	call place_cell
	
	bne a0, zero, cell_placed	# If a0 == 1, placement succeeded
	
	# Placement failed: print error and retry the same cell number
	la a0, invalid_cell_msg
	li a7, 4
	ecall
	j create_loop

cell_placed:
	addi s0, s0, 1		# Advance to next cell
	j create_loop
	
create_done:
	li t0, CELLS_TO_PLACE
	la t1, population
	sw t0, 0(t1)		# Set initial population to 12
	la t1, largest_population
	sw t0, 0(t1)		# Set initial largest_population to 12
	
	lw s0, 8(sp)
	lw ra, 12(sp)
	addi sp, sp, 16


ret

# ---------------------------------------------------------
# place_cell
# Validates a visible row and column and places one living byte
# if the requested location is valid and currently empty.
# ---------------------------------------------------------
place_cell:
	li t0, VISIBLE_SIDE # Load coordinate limit
	blt a1, zero, place_fail # Reject negative row
	bge a1, t0, place_fail # Reject row 10 or higher
	blt a2, zero, place_fail # Reject negative column
	bge a2, t0, place_fail # Reject column 10 or higher

# Convert the coordinates
	addi t1, a1, 1 # Convert to actual row
	addi t2, a2, 1 # Convert to actual column

# Calculate the memory address: FORMULA: Address = Base + ((row + 1) * 12) + (column + 1)	
	li t0, BOARD_SIDE # Load actual board width
	mul t3, t1, t0 # Multiply row by board width
	add t3, t3, t2 # Calculate cell offset
	add t3, a0, t3 # Calculate cell address

# Check whether the cell is occupied

	lbu t4, 0(t3) # Load current cell value
	bne t4, zero, place_fail # Reject occupied cell
	
# Place the living cell
	li t4, 1 # Living cell value
	sb t4, 0(t3) # Place living cell
	li a0, 1 # Return success
	ret

# Handle unsuccessful placement
place_fail: 
	li a0, 0 # return failure
	ret

# ---------------------------------------------------------
# run_simulation
# Validates a requested generation count, repeatedly calculates
# new boards, swaps board pointers, and updates all statistics.
# ---------------------------------------------------------
run_simulation:

ret

# ---------------------------------------------------------
# display_board
# Displays the current generation number, current population,
# and the visible 10 x 10 portion of a board.
# ---------------------------------------------------------
display_board:
	mv t0, a0 #preserve board starting address
	
	la a0, generation_text # Loads generation message
	li a7, 4
	ecall
	
	lw a0, generation # Loads current generation number
	li a7, 1
	ecall
	
	la a0, newline #print newline
	li a7, 4
	ecall
	
	la a0, population_text # Loads population message
	li a7, 4
	ecall
	
	lw a0, population # Loads current population
	li a7, 1
	ecall
	
	 la a0, newline          # Print two newlines
         li a7, 4
    	 ecall
    	 ecall
	 
	 li t1, 1 # Start at first visible row
	 li t3, BOARD_SIDE # Load actual board width
	 li t4, VISIBLE_SIDE 
	 addi t4, t4, 1 # Set Loop stopping value at 11. We use 11 as the stopping value so that our loops terminate after processing row or column 10.
	 
display_row_loop:
	bge t1, t4, display_done # Stop after the last visible row
	li t2, 1 # Start at first visible column
	
display_col_loop:
	bge t2, t4, display_next_row # Check if row is complete
	
	mul t5, t1, t3 # Multiply row by board width
	add t5, t5, t2 # Add column to get the offset
	add t5, t0, t5 # Calculate cell address
	lbu t6, 0(t5) # Load current cell value
	
	beq t6, zero, display_dead # Check if cell is dead
	
	li a0, 35 # ASCII value for # character
	j display_print
	
display_dead:
	li a0, 46 # ASCII value for . character

display_print: 
	li a7, 11 #Print character service
	ecall

	addi t2, t2, 1 # Move to next column
	j display_col_loop # Repeat column loop
	
display_next_row:
	li a0, 10 # ASCII newline
	li a7, 11
	ecall
	
	addi t1, t1, 1 # Move to next row
	j display_row_loop # Repeat row loop

display_done:
	ret # Return to caller
	
	
	

# ---------------------------------------------------------
# count_neighbors
# Counts the eight living cells surrounding one visible cell.
# The invisible border makes all eight byte addresses valid.
# ---------------------------------------------------------
count_neighbors:
li t0, BOARD_SIDE
	mul t0, a1, t0              # row * 12
	add t0, t0, a2              # + col
	add t0, a0, t0              # t0 = address of center cell
	
	li t1, 0                    # t1 = living neighbor count
	lbu t2, -13(t0)             # top-left
	add t1, t1, t2
	lbu t2, -12(t0)             # top
	add t1, t1, t2
	lbu t2, -11(t0)             # top-right
	add t1, t1, t2
	
	lbu t2, -1(t0)              # left
	add t1, t1, t2
	lbu t2, 1(t0)               # right
	add t1, t1, t2
	
	lbu t2, 11(t0)              # bottom-left
	add t1, t1, t2
	lbu t2, 12(t0)              # bottom
	add t1, t1, t2
	lbu t2, 13(t0)              # bottom-right
	add t1, t1, t2
	
	mv a0, t1                   # return neighbor count



ret

# ---------------------------------------------------------
# calculate_generation
# Clears the next board, processes all visible cells with nested
# loops, calls count_neighbors, and writes the complete next state.
# ---------------------------------------------------------
calculate_generation:

ret

# ---------------------------------------------------------
# count_population
# Counts living cells in the visible 10 x 10 portion of a board.
# ---------------------------------------------------------
count_population:

ret

# ---------------------------------------------------------
# display_statistics
# Displays generation, population, largest population, completed
# generations, score, and alive or extinct status.
# ---------------------------------------------------------
display_statistics:

ret
   
# ---------------------------------------------------------
# Exit the program
# ---------------------------------------------------------
exit:
    li a7, 10
    ecall
