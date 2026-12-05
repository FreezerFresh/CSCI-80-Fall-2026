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


    largest_population_text: .asciz "Largest population: "
    completed_generations_text: .asciz "Generations completed: "
    score_text: .asciz "Current score: "
    status_text: .asciz "Colony status: "
    alive_text: .asciz "Alive\n"
    extinct_text: .asciz "Extinct\n"
	menu_text: .asciz "\nRISC-V Colony\n\n1. Load the test pattern\n2. Create a colony\n3. Run the simulation\n4. Display the current board\n5. Clear the board\n6. Display statistics\n0. Quit\n\nSelection: "
	invalid_menu_msg: .asciz "Invalid selection, please try again.\n"

gen_prompt:       .asciz "Number of generations (1-100): "
invalid_gen_msg:  .asciz "Invalid number. Please enter 1-100.\n"
extinct_msg:      .asciz "The colony is extinct. No more generations are possible.\n"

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
    andi sp, sp, -16 #align stack pointer
	call reset_colony # Initialize boards and statistics

menu_loop:
    la a0, menu_text # Load menu string address
	li a7, 4	# Print string service
	ecall	#Display menu

	li a7, 5 # Read integer service
	ecall	# Read menu selection
	mv t0, a0 # Store user's selection

	beq t0, zero, exit # Option 0
	li t1, 1
	beq t0, t1, menu_load # Option 1

	li t1, 2
	beq t0, t1, menu_create # Option 2

	li t1, 3
	beq t0, t1, menu_run # Option 3

	li t1, 4
	beq t0, t1, menu_display # Option 4

	li t1, 5
	beq t0, t1, menu_clear # Option 5

	li t1, 6
	beq t0, t1, menu_stats # Option 6
	j menu_invalid # Invalid selection

menu_load:
	call load_test_pattern
	j menu_loop
menu_create:
    call create_colony
    j menu_loop

menu_run:
    call run_simulation
    j menu_loop

menu_display:
    lw a0, current_board
    call display_board
    j menu_loop

menu_clear:
    call reset_colony
    j menu_loop

menu_stats:
    call display_statistics
    j menu_loop

menu_invalid:
    la a0, invalid_menu_msg
    li a7, 4
    ecall
    j menu_loop	
    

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
#
# Arguments:
#     none
#
# Returns:
#     none
#
# Modifies:
#     a0, a1, a7, t0-t5
#
# Stack frame:
#     12(sp) = saved ra
#      8(sp) = saved s0
# ---------------------------------------------------------
run_simulation:
    addi sp, sp, -16              # Make room for 16 bytes on the stack (keeps 16-byte alignment)
    sw ra, 12(sp)                 # Save return address; our calls below would overwrite ra
    sw s0, 8(sp)                  # Save caller's s0; we must restore it before returning

    lw t0, population             # Load the current population into t0
    beq t0, zero, sim_extinct     # If population is 0, nothing can grow, so skip to extinct message

sim_prompt:
    la a0, gen_prompt             # a0 = address of "Number of generations (1-100): "
    li a7, 4                      # Service 4 = print string
    ecall                         # Print the prompt

    li a7, 5                      # Service 5 = read integer
    ecall                         # Read the user's number; result arrives in a0

    li t0, 1                      # t0 = 1, the lowest allowed value
    blt a0, t0, sim_invalid       # If input < 1, reject it
    li t0, 100                    # t0 = 100, the highest allowed value
    bgt a0, t0, sim_invalid       # If input > 100, reject it

    mv s0, a0                     # s0 = generations left to run (s register survives calls)
    j sim_loop                    # Input is valid; start simulating

sim_invalid:
    la a0, invalid_gen_msg        # a0 = address of the error message
    li a7, 4                      # Service 4 = print string
    ecall                         # Print the error
    j sim_prompt                  # Go back and ask again

sim_loop:
    beq s0, zero, sim_show        # If no generations left, go display the final board

    lw a0, current_board          # Argument 1: address of the board we read from
    lw a1, next_board             # Argument 2: address of the board we write into
    call calculate_generation     # Build the whole next generation in the next board

    lw t0, current_board          # t0 = old current board address
    lw t1, next_board             # t1 = old next board address (now holds the new generation)
    la t2, current_board          # t2 = address of the current_board variable
    sw t1, 0(t2)                  # current_board now points to the new generation
    la t2, next_board             # t2 = address of the next_board variable
    sw t0, 0(t2)                  # next_board now points to the old board (reused next time)

    lw a0, current_board          # Argument: the new current board
    call count_population         # Count living cells; result returned in a0
    la t0, population             # t0 = address of the population variable
    sw a0, 0(t0)                  # Save the new population (a0 still holds it after this)

    la t0, generation             # t0 = address of the generation variable
    lw t1, 0(t0)                  # t1 = current generation number
    addi t1, t1, 1                # Add 1 to it
    sw t1, 0(t0)                  # Store the updated generation number

    la t0, generations_completed  # t0 = address of generations_completed
    lw t1, 0(t0)                  # t1 = generations completed so far
    addi t1, t1, 1                # Add 1 to it
    sw t1, 0(t0)                  # Store it; t1 keeps this value for the bonus check below

    lw t2, largest_population     # t2 = largest population recorded so far
    ble a0, t2, sim_skip_largest  # If new population <= record, the record stays
    la t3, largest_population     # t3 = address of largest_population
    sw a0, 0(t3)                  # New record: store the current population

sim_skip_largest:
    la t3, score                  # t3 = address of the score variable
    lw t4, 0(t3)                  # t4 = current score
    add t4, t4, a0                # Score += population after this generation

    li t5, 20                     # t5 = 20, the generation that earns the bonus
    bne t1, t5, sim_no_bonus      # If this isn't the 20th completed generation, no bonus
    beq a0, zero, sim_no_bonus    # If the colony died this generation, no bonus
    addi t4, t4, 100              # Still alive at generation 20: add the 100-point bonus

sim_no_bonus:
    sw t4, 0(t3)                  # Store the updated score

    beq a0, zero, sim_extinct_show  # If population hit 0, stop early

    addi s0, s0, -1               # One fewer generation left to run
    j sim_loop                    # Run the next generation

sim_extinct_show:
    lw a0, current_board          # Argument: the (now empty) current board
    call display_board            # Show the final board before the message

sim_extinct:
    la a0, extinct_msg            # a0 = address of the extinct message
    li a7, 4                      # Service 4 = print string
    ecall                         # Tell the user no more generations are possible
    j sim_done                    # Skip the normal display and go clean up

sim_show:
    lw a0, current_board          # Argument: the board after the last generation
    call display_board            # Print generation, population and the 10x10 grid

sim_done:
    lw s0, 8(sp)                  # Restore the caller's s0
    lw ra, 12(sp)                 # Restore our return address
    addi sp, sp, 16               # Free the 16 bytes we reserved


ret                               # Go back to the menu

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
	#makes space in stack for return address s0 s1 s2 and s3
	addi sp, sp, -32 
	sw ra, 28(sp)  
	sw s0, 24(sp) 
	sw s1, 20(sp)  
	sw s2, 16(sp)  
	sw s3, 12(sp)  
	
	mv s0, a0 # keeps current board address in s0
	mv s1, a1 # keeps next board address in s1
	
	mv a0, s1 # put next board address in a0
	call clear_board # wipe next board to all zeros with call
	
	li s2, 1 # start row counter at 1

calc_row_loop:
	li t0, VISIBLE_SIDE # loads 10
	addi t0, t0, 1 # make loop limit 11
	bge s2, t0, calc_done # if row >= 11, we are done
	
	li s3, 1 # start column counter at 1

calc_col_loop:
	li t0, VISIBLE_SIDE # load 10
	addi t0, t0, 1 # make loop limit 11
	bge s3, t0, calc_next_row # if col >= 11, go to next row

	mv a0, s0 # current board address
	mv a1, s2 # current row
	mv a2, s3 # current column
	call count_neighbors # count living neighbors, result comes back in a0

	li t0, BOARD_SIDE # load board width (12)
	mul t0, s2, t0 # row * 12
	add t0, t0, s3 # (row * 12) + col = cell offset

	add t1, s0, t0 # current board + offset = cell address
	lbu t1, 0(t1) # load current cell (0 = dead, 1 = alive)

	li t2, 3 # load 3 to check neighbor count
	beq a0, t2, cell_lives # if 3 neighbors, cell is alive next gen

	beq t1, zero, cell_dies # if dead and not 3 neighbors, stay dead
	li t2, 2 # load 2 to check neighbor count
	beq a0, t2, cell_lives # if alive and 2 neighbors, survive

cell_dies:
	li t3, 0 # next state is dead (0)
	j write_next_cell # jump to save it

cell_lives:
	li t3, 1 # next state is alive (1)

write_next_cell:
	add t2, s1, t0 # next board + offset = cell address
	sb t3, 0(t2) # store new cell state (0 or 1)
	
	addi s3, s3, 1 # move to next column
	j calc_col_loop # repeat column loop

calc_next_row:
	addi s2, s2, 1 # move to next row
	j calc_row_loop # repeat row loop

calc_done:
	#restores stack
	lw s3, 12(sp) 
	lw s2, 16(sp)
	lw s1, 20(sp)
	lw s0, 24(sp)
	lw ra, 28(sp)
	addi sp, sp, 32
ret

# ---------------------------------------------------------
# count_population
# Counts living cells in the visible 10 x 10 portion of a board.
# ---------------------------------------------------------
count_population:

#takes starting address of 12x12 board in a0 then returns total living cell count back in a0
	li t0, 0                    # t0 = living cell count
	li t1, 1                    # t1 = row (1 to 10)
	li t3, BOARD_SIDE           # t3 = 12
	li t4, VISIBLE_SIDE
	addi t4, t4, 1              # t4 = 11 (loop limit)
	
pop_row_loop:
	bge t1, t4, pop_done        # stop after row 10
	li t2, 1                    # t2 = col (1 to 10)

pop_col_loop:
	bge t2, t4, pop_next_row    # stop after col 10
	mul t5, t1, t3              # row * 12
	add t5, t5, t2              # + col
	add t5, a0, t5              # cell address
	lbu t5, 0(t5)               # load cell value (0 or 1)
	add t0, t0, t5              # add to total
	addi t2, t2, 1              # col incremeent
	j pop_col_loop

pop_next_row:
	addi t1, t1, 1              # row++
	j pop_row_loop
	
pop_done:
	mv a0, t0                   # return total population as a0

ret


# ---------------------------------------------------------
# display_statistics
# Displays the current generation, current population,
# largest population, completed generations, score,
# and whether the colony is alive or extinct.
#
# Arguments:
#     none
#
# Returns:
#     none
#
# Modifies:
#     a0, a7, t0
#
# Stack frame:
#     none
# ---------------------------------------------------------
display_statistics:          # code starts from here

    # Print current generation label
    la a0, generation_text
    li a7, 4
    ecall

    # Load and print current generation number
    lw a0, generation
    li a7, 1
    ecall

    # Print newline
    la a0, newline
    li a7, 4
    ecall

    # Print current population label
    la a0, population_text
    li a7, 4
    ecall

    # Load and print current population
    lw a0, population
    li a7, 1
    ecall

    # Print newline
    la a0, newline
    li a7, 4
    ecall

    # Print largest population label
    la a0, largest_population_text
    li a7, 4
    ecall

    # Load and print largest population reached
    lw a0, largest_population
    li a7, 1
    ecall

    # Print newline
    la a0, newline
    li a7, 4
    ecall

    # Print completed generations label
    la a0, completed_generations_text
    li a7, 4
    ecall

    # Load and print number of completed generations
    lw a0, generations_completed
    li a7, 1
    ecall

    # Print newline
    la a0, newline
    li a7, 4
    ecall

    # Print current score label
    la a0, score_text
    li a7, 4
    ecall

    # Load and print accumulated score
    lw a0, score
    li a7, 1
    ecall

    # Print newline
    la a0, newline
    li a7, 4
    ecall

    # Print colony status label
    la a0, status_text
    li a7, 4
    ecall

    # Load current population to determine colony status
    lw t0, population

    # If population is zero, the colony is extinct
    beq t0, zero, statistics_extinct

    # Otherwise, the colony is still alive
    la a0, alive_text
    li a7, 4
    ecall

    # Skip the extinct message
    j statistics_done

statistics_extinct:

    # Print extinct status
    la a0, extinct_text
    li a7, 4
    ecall

statistics_done:

    # Return to the calling procedure

ret


# Overall explanation for display statistics  by B:
# This procedure displays all the current statistics of the colony
# by retrieving the values stored in memory. It prints the current
# generation, population, largest population reached, total
# generations completed, and accumulated score. We use la to load
# the address of each message and lw to retrieve the actual integer
# values stored in the statistics variables. The ecall service 4
# prints strings, while service 1 prints integers. After displaying
# the numerical statistics, the procedure checks whether the current
# population is zero. If it is zero, the colony is extinct;
# otherwise, the colony is alive. This procedure only reads and
# displays information without modifying the board or its statistics.
# No stack frame is needed because this procedure does not call
# any other procedures or modify saved registers. Finally, ret
# returns control to the calling procedure.

# ---------------------------------------------------------
# Exit the program
# ---------------------------------------------------------
exit:
    li a7, 10
    ecall
