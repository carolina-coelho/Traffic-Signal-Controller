# Traffic Light Control System (P16 Assembly)

This project implements an embedded traffic light control system designed for the **SDP16 architecture**. Written entirely in **P16 Assembly**, 
the system manages the synchronization between vehicle traffic and pedestrian crossing requests using a robust Finite State Machine (FSM) 
and hardware interrupts.

## Architecture Overview

The system is designed to be reactive and timing-precise, ensuring safety at the crossing point.

The workflow follows a **Hardware-Software Interface** model:
* **Physical Inputs** (Buttons/Switches) → **Interrupt Service Routine** (PTC Timer) → **State Transitions** (Logic) → **Actuators** (LEDs/Signals).
* **Finite State Machine** (FSM): The core logic transitions through specific states (Vehicle Green, Yellow, Red, and Pedestrian Green/Blinking).
* **Interrupt Handling**: Uses a Programmable Timer Counter (PTC) to manage time-critical events without blocking the main execution loop unnecessarily.
* **Memory-Mapped I/O**: Direct interaction with hardware ports for reading sensor data and controlling the light signals.

## Project Structure

```
├── projeto_final.S       # Core source code (P16 Assembly)
├── projeto_final.hex     # Compiled machine code for the processor
└── projeto_final.lst     # Detailed assembly listing and symbol table
```

## Technologies Used

| Technology | Purpose |
| :--- | :--- |
| **P16 Assembly** | Low-level implementation for direct hardware control |
| **PTC (Timer)** | Precise time management and interrupt generation |
| **FSM Logic** | Deterministic control of traffic light sequences |
| **Memory-Mapped I/O** | Interface with physical switches, buttons, and LEDs |
| **Binary/Hex Encoding** | Data representation for hardware port manipulation |

## Key Features

### 1. Interrupt-Driven Timing
Instead of simple "busy-wait" loops, the system leverages the **PTC (Programmable Timer Counter)**. 
This allows the CPU to handle background tasks while waiting for precise intervals, improving system responsiveness.

### 2. Configurable Crossing Times
The duration of the pedestrian crossing phase is not hardcoded. It can be adjusted dynamically via input switches, 
allowing the system to adapt to different traffic densities:
* Mappable time intervals (e.g., 10s to 60s).
* Real-time reading of configuration ports.

### 3. Safety-First State Machine
The FSM ensures that conflicting lights (e.g., Vehicle Green and Pedestrian Green) can never occur simultaneously.
* **Pedestrian Request**: Stores the button press event and waits for the safe window to transition.
* **Transition States**: Mandatory "Yellow" and "All Red" buffers for traffic safety.
* **Blinking Alerts**: Visual feedback for the end of the pedestrian phase.

### 4. Optimized Memory Usage
As an assembly project, it features manual stack management and register optimization to minimize the memory footprint and maximize 
execution speed.

## System Workflow
1. **Initialization**: Sets up the stack pointer, configures the PTC, and enables global interrupts.
2. **Idle State**: Vehicles have a green light until a pedestrian presses the crossing button.
3. **Request Handling**: The system detects the input and initiates the "Stop Traffic" sequence (Green → Yellow → Red).
4. **Pedestrian Phase**: Pedestrians are granted a green light for the duration configured in the input ports.
5. **Recovery**: The pedestrian light blinks/turns red, and traffic is released back to the initial state.
